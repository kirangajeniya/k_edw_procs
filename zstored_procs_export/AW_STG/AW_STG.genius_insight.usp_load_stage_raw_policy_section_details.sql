-- Database: AW_STG
-- Schema: genius_insight
-- Procedure: usp_load_stage_raw_policy_section_details


CREATE PROCEDURE genius_insight.usp_load_stage_raw_policy_section_details
AS 
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_work_to_do bit = 0,
		@v_batch_key int 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, 'GENIUS')

	EXEC etl.dbo.get_batch_key @v_process_name, 'GENIUS', @ps_batch_key = @v_batch_key OUTPUT
    BEGIN TRY 

        BEGIN TRANSACTION 
				
		TRUNCATE TABLE genius_insight.stage_raw_policy_section_details;
			
		DECLARE @v_source_key TINYINT
  
		SELECT TOP 1 @v_source_key =
                                source_key
                         FROM   INSIGHT.dbo.sources
                         WHERE  source_name = 'GENIUS';      
				
		WITH    zume_max
          AS ( SELECT   zume.MEMANU , -- Master Number
                        zume.MEMASE , -- Master Sequence
                        MAX(zume.MEEDNO) AS MAX_MEEDNO -- Max Endorsement No
               FROM     aw_src.genius_insight.ZUMEDF00_MasterEndorsement zume
               WHERE    zume.MEMAI1 = '1'
               GROUP BY zume.MEMANU ,
                        zume.MEMASE
             ),
        zuen_max
          AS ( SELECT   zuen.ENMANU , -- Master Number
                        zuen.ENMASE , -- Master Sequence
                        zuen.ENRKRS , -- Section Sequence
                        zuen.ENSDSQ , -- Section Detail Sequence
                        MAX(zuen.ENEDNO) AS MAX_ENEDNO -- Max Endorsement No
               FROM     AW_SRC.genius_insight.ZUENDF00_SectionDetEndorsement zuen
               GROUP BY zuen.ENMANU , -- Master Number
                        zuen.ENMASE , -- Master Sequence
                        zuen.ENRKRS , -- Section Sequence
                        zuen.ENSDSQ -- Section Detail Sequence
             ),
        --deductions
        --  AS ( SELECT   ZUDD.DDMANU ,
        --                ZUDD.DDMASE ,
        --                ZUDD.DDDGSQ ,
        --                ZUDD.DDDGVS ,
        --                SUM(ZUDD.DDDDAS) AS DDDDAS ,
        --                SUM(DDDDPC) AS DDDDPC
        --       FROM     AW_SRC.[genius_insight].ZUDDDF00_Deduction ZUDD
        --       GROUP BY ZUDD.DDMANU ,
        --                ZUDD.DDMASE ,
        --                ZUDD.DDDGSQ ,
        --                ZUDD.DDDGVS
        --     ),
        coverage_endorsement_premiums
          AS ( SELECT   CEMANU , -- Master Number
                        CEMASE , --	Master Sequence
                        COEDNO , -- Endorsement number from ZUCO
                        CERKRS , -- Section Sequence
                        CESDSQ , -- Section Detail Sequence
                        SUM(CECVA1) AS CECVA1 -- Premium 
               FROM     AW_SRC.genius_insight.ZUCEDF00_CoverageEndorsement zuce
                        INNER JOIN --//getting the latest coverage as per ZUCO
                        AW_SRC.genius_insight.ZUCODF00_Coverage zuco ON zuce.CEMANU = zuco.COMANU
                                                              AND zuce.CEMASE = zuco.COMASE
                                                              AND zuce.CERKRS = zuco.CORKRS
                                                              AND zuce.CESDSQ = zuco.COSDSQ
                                                              AND zuce.CEEDNO <= zuco.COEDNO
                                                              AND COCTCO = 'PREM'
               GROUP BY CEMANU , -- Master Number
                        CEMASE , --	Master Sequence
                        COEDNO , -- Endorsement number from ZUCO
                        CERKRS , -- Section Sequence
                        CESDSQ -- Section Detail Sequence
                        
             ),
        raw_policy_section_details
          AS ( SELECT   
		  
						CAST(CAST(ZUEN.ENMANU AS VARCHAR(10)) + CAST(ZUEN.ENMASE AS VARCHAR(10)) AS BIGINT) AS external_policy_key,
						CAST(CAST(ZUEN.ENMANU AS VARCHAR(10)) + CAST(ZUEN.ENMASE AS VARCHAR(10)) + CAST(ZUEN.ENRKRS AS VARCHAR(10)) AS BIGINT) AS external_policy_section_key ,
						
						ZUEN.ENMANU , -- Master Number
                        ZUEN.ENMASE , -- Master Sequence
                        ZUEN.ENRKRS , -- Section Sequence
                        ZUEN.ENSDSQ , -- Section Detail Sequence
                        ZUSP.SPSPWL , -- written_line_percentage / actual_signed_line_percentage ,
                        ZUSP.SPSPSL , -- signed_line_percentage ,
                        ZUSP.SPPCOP , -- broker_order_percentage ,
                        ZUSP.SPSATS , -- signed_order_percentage ,
                        ZUSP.SPSPES , -- estimated_signed_line_percentage ,
                        ZUSP.SPSPSP , -- share_percentage Share of Whole % (which is Signed Line as a percentage of Signed Order)
                        ZUCO.COOGCU , -- original_currency ,
                        ZUCO.COEAEA , -- section_exchange_rate ,
                        SUM(ZUCE.CECVA1) AS CECVA1 , -- section_premium_100 , -- this is stored in original currency. The accounting currency is USD.
                        ZUEN.ENA1CD , -- region ,
                        ZUEN.ENA2CD , -- country,
                        ZUEN.ENA3CD , -- state ,
                        ZUEN.ENC4CD , -- geography_code ,
                        ZUEN.ENC1CD , -- department / product,
                        ZUEN.ENC2CD , -- line_of_business ,
                        ZUEN.ENC3CD , -- PUC ,
                        --CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        --+ CAST(ZUEN.ENMASE AS VARCHAR(10))
                        --+ CAST(ZUEN.ENRKRS AS VARCHAR(10)) AS BIGINT) AS policy_section 
                        ZUEN.ENEDNO,
						ZUCO.COEDNO,
						@v_source_key AS source_key
               FROM     --AW_SRC.[genius_insight].ZUCEDF00_CoverageEndorsement zuce
                        coverage_endorsement_premiums zuce
                        INNER JOIN --//getting the latest coverage as per ZUCO
                        AW_SRC.genius_insight.ZUCODF00_Coverage zuco ON zuce.CEMANU = zuco.COMANU
                                                              AND zuce.CEMASE = zuco.COMASE
                                                              AND zuce.CERKRS = zuco.CORKRS
                                                              AND zuce.CESDSQ = zuco.COSDSQ
                                                              AND zuce.COEDNO = zuco.COEDNO
                        LEFT JOIN AW_SRC.genius_insight.ZUENDF00_SectionDetEndorsement zuen ON zuce.CEMANU = zuen.ENMANU
                                                              AND zuce.CEMASE = zuen.ENMASE
                                                              AND zuce.CESDSQ = zuen.ENSDSQ
                                                              AND zuce.CERKRS = zuen.ENRKRS
                        INNER JOIN --//getting the latest section details as per the max endorsement number
                        zuen_max ON zuen.ENMANU = zuen_max.ENMANU
                                    AND zuen.ENMASE = zuen_max.ENMASE
                                    AND zuen.ENSDSQ = zuen_max.ENSDSQ
                                    AND zuen.ENRKRS = zuen_max.ENRKRS
                                    AND zuen.ENEDNO = zuen_max.MAX_ENEDNO
                        LEFT JOIN AW_SRC.genius_insight.ZUMEDF00_MasterEndorsement zume ON zuce.CEMANU = zume.MEMANU
                                                              AND zuce.CEMASE = zume.MEMASE
                        INNER JOIN --// getting the latest policy details as per the max endorsement number 
                        zume_max ON zume.MEMANU = zume_max.MEMANU
                                    AND zume.MEMASE = zume_max.MEMASE
                                    AND zume.MEEDNO = zume_max.MAX_MEEDNO
                        INNER JOIN AW_SRC.genius_insight.ZUSKDF00_Section ZUSK ON ZUSK.SKMANU = ZUCE.CEMANU
                                                              AND ZUSK.SKMASE = ZUCE.CEMASE
                                                              AND ZUSK.SKRKRS = ZUCE.CERKRS
                        LEFT JOIN AW_SRC.genius_insight.ZUGSDF00_ParticipationGroup ZUGS --// consider joining this directly to ZUMA/ZUME
                        ON ZUSK.SKMANU = ZUGS.GSMANU
                           AND ZUSK.SKMASE = ZUGS.GSMASE	
						LEFT JOIN AW_SRC.genius_insight.ZUGPDF00_ParticipationGroupVers ZUGP ON ZUGS.GSGSGN = ZUGP.GPGSGN	
						LEFT JOIN AW_SRC.genius_insight.ZUSPDF00_Participation ZUSP ON ZUGP.GPGSGN = ZUSP.SPGSGN
                                                              AND ZUGP.GPGPMT = ZUSP.SPGPMT
                                                              AND ZUGP.GPGPSQ = ZUSP.SPGPSQ	
						LEFT JOIN AW_SRC.[genius_insight].ZUDGDF00_DeductionGroup ZUDG ON ZUCE.CEMANU = ZUDG.DGMANU
                                                              AND ZUCE.CEMASE = ZUDG.DGMASE
                                                              AND ZUCO.CODGSQ = ZUDG.DGDGSQ	
						LEFT JOIN AW_SRC.[genius_insight].ZUDVDF00_DeductionGroupVersion ZUDV ON ZUDG.DGMANU = ZUDV.DVMANU
                                                              AND ZUDG.DGMASE = ZUDV.DVMASE
                                                              AND ZUDG.DGDGSQ = ZUDV.DVDGSQ	
               WHERE    1 = 1
                        AND ZUME.MEMAI1 = '1' -- only bringing back policies (not quotes etc)
                        AND ZUCO.COCTCO = 'PREM' -- only bring back the premium related endorsements off of coverage.
               GROUP BY ZUEN.ENMANU , -- Master Number
                        ZUEN.ENMASE , -- Master Sequence
                        ZUEN.ENRKRS , -- Section Sequence
                        ZUEN.ENSDSQ , -- Section Detail Sequence
						ZUSP.SPSPWL ,
                        ZUSP.SPSPSL ,
                        ZUSP.SPSPWL ,
                        ZUSP.SPPCOP ,
                        ZUSP.SPSATS ,
                        ZUSP.SPSPES ,
                        ZUCO.COEAEA ,
                        ZUCO.COOGCU ,
                        ZUSP.SPSPSP , -- not essential to be in the select
                        ZUEN.ENA1CD ,
                        ZUEN.ENA2CD ,
                        ZUEN.ENA3CD ,
                        ZUEN.ENC1CD ,
                        ZUEN.ENC2CD ,
                        ZUEN.ENC3CD ,
                        ZUEN.ENC4CD ,
                        ZUEN.ENEDNO , 
						zuco.COEDNO
             )
	INSERT INTO genius_insight.stage_raw_policy_section_details
    SELECT  *
    FROM    raw_policy_section_details	
									
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)                                   

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'GENIUS'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading genius_insight.stage_raw_policy_section_details'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'GENIUS'				
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

