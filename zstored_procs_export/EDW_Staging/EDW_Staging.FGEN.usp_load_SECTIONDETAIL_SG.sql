-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_SECTIONDETAIL_SG


CREATE PROCEDURE [FGEN].[usp_load_SECTIONDETAIL_SG]
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

		DECLARE @source_key TINYINT
		
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'FGEN SINGAPORE'
        
		DELETE EDW_Staging.FGEN.SectionDetail WHERE source_key = @source_key 

		INSERT  INTO EDW_Staging.FGEN.SectionDetail
        ( PolicyCode ,
          SectionCode ,
          SectionDetailCode ,
          SectionDetailName ,
          SectionDetailEndorsementNumber ,
          SectionDetailEndorsementStartDate ,
          SectionDetailEndorsementEndDate ,
          Kalido_TransactionDateTime ,
          TIV ,
          TIV_ExchangeRate ,
          Occurrence_Limit ,
          Occurrence_ExchangeRate ,
          Aggregate_Liability_Limit ,
          Aggregate_Liability_ExchangeRate ,
          Aggregate_Sublimit_Amount ,
          Aggregate_Sublimit_ExchangeRate ,
          ProductCode ,
          LOBCode ,
          Industry_Class ,
          PUCCode,
		  PLCY_SD_RSK_LOC_CD ,
		  PLCY_SD_AREA_2_CD ,
		  PLCY_SD_AREA_3_CD ,
		  OriginalCurrency ,
		  source_key

        )
		  SELECT    sd.IUWP2_POL_NO AS PolicyCode ,
                    sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO AS SectionCode ,
                    ( sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_' + sd.IUWP2_SECT_NO ) AS SectionDetailCode ,
                    ( sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_' + sd.IUWP2_SECT_NO + '_' + ISNULL(c.IAXCL_DC,'Uncoded'))  AS SectionDetailName ,
                    MAX(sd.IUWP2_POL_ENDT_NO) OVER (PARTITION BY sd.IUWP2_POL_NO) AS SectionDetailEndorsementNumber ,
                    EDW_Staging.FGEN.convert_to_date( sd.IUWP2_ITEM_EFF_DT ) AS SectionDetailEndorsementStartDate ,
                    EDW_Staging.FGEN.convert_to_date( sd.IUWP2_ITEM_TO_DT ) AS SectionDetailEndorsementEndDate ,
                    EDW_Staging.FGEN.convert_to_date( sd.IUWP2_ITEM_EFF_DT ) AS Kalido_TransactionDateTime ,
                    sd.IUWP2_INCR_SI AS TIV ,
                    sd.IUWP2_SI_CURR_RATE AS TIV_ExchangeRate ,
                    sd.IUWP2_INCR_SI AS Occurrence_Limit ,
                    sd.IUWP2_SI_CURR_RATE AS Occurrence_ExchangeRate ,
                    NULL AS Aggregate_Liability_Limit ,
                    NULL AS Aggregate_Liability_ExchangeRate ,
                    NULL AS Aggregate_Sublimit_Amount ,
                    NULL AS Aggregate_Sublimit_ExchangeRate ,
					pm.IUWP1_PRD_CD   AS ProductCode ,
                    map.EDWSectionCode  AS LOBCode ,
                    sd.IUWP2_SECT_CL  AS IndustryClass ,
					'-9999' AS PUCCode ,
					CASE WHEN ISNULL(sd.IUWP2_TERR_CD,'') ='' THEN '-9999' ELSE sd.IUWP2_TERR_CD END AS PLCY_SD_RSK_LOC_CD ,--region
					CASE WHEN ISNULL(LEFT(IUWP2_TR_TRVL_CTRY_CD,3),'') = '' THEN '-9999' ELSE LEFT(IUWP2_TR_TRVL_CTRY_CD,3) END AS PLCY_SD_AREA_2_CD , --country
                    '-9999' AS PLCY_SD_AREA_3_CD ,--state
					sd.IUWP2_PREM_CURR AS OriginalCurrency ,
                    @source_key AS source_key 
					
          FROM      --AW_SRC.FGEN_SG.IUMPL2I sd
					(
								SELECT 
									DISTINCT
										IUWP2_POL_NO, 
										IUWP2_ITEM_NO,
										IUWP2_SECT_NO, 
										--MAX(IUWP2_POL_ENDT_NO) OVER (PARTITION BY IUWP2_POL_NO) AS IUWP2_POL_ENDT_NO,
										IUWP2_POL_ENDT_NO,
										IUWP2_ITEM_EFF_DT, 
										IUWP2_ITEM_TO_DT, 
										/*
											Santosh - 12/Oct/2017 - When Policy was prorated cancelled, the SI was negative for latest endorsment and thus negative value was coming for occcurence_limit and TIV which is wrong. 
											To fix this we need to sum up all the SI for each endorsements for a given policy.
										*/
										SUM(IUWP2_INCR_SI) OVER (PARTITION BY IUWP2_POL_NO) AS IUWP2_INCR_SI,
										IUWP2_SI_CURR_RATE, 
										IUWP2_SECT_CL,
										IUWP2_TERR_CD,
										IUWP2_PREM_CURR,
										CLASS_CODE
								FROM 
									AW_SRC.FGEN_SG.IUMPL2I WITH (NOLOCK)
							) AS sd
					INNER JOIN AW_SRC.FGEN_SG.IUMPL2H sd_m ON sd_m.IUWP2_POL_NO = sd.IUWP2_POL_NO
															  AND sd_m.IUWP2_LAST_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
															  AND sd_m.IUWP2_ITEM_NO = sd.IUWP2_ITEM_NO
															  AND sd_m.IUWP2_SECT_NO = sd.IUWP2_SECT_NO
					INNER JOIN AW_SRC.FGEN_SG.IUMPL2T sdt ON sdt.IUWP2_POL_NO = sd.IUWP2_POL_NO
															 AND sdt.IUWP2_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
															 AND sdt.IUWP2_ITEM_NO = sd.IUWP2_ITEM_NO
															 AND sdt.IUWP2_SECT_NO = sd.IUWP2_SECT_NO

                    LEFT JOIN AW_SRC.FGEN_SG.IUMPL1A pm ON pm.IUWP1_POL_NO = sd.IUWP2_POL_NO
                                                           AND pm.IUWP1_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO 
                    LEFT JOIN AW_SRC.FGEN_SG.IAXMCLCD c ON c.IAXCL_CD = sd.IUWP2_SECT_CL 
					LEFT JOIN DM_DataStandard.fgen.map_fgen_lob map ON map.ClassCode = sd.CLASS_CODE AND map.source_key = @source_key
		 WHERE		
					1=1
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		UPDATE STATISTICS EDW_Staging.FGEN.Sectiondetail;
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;