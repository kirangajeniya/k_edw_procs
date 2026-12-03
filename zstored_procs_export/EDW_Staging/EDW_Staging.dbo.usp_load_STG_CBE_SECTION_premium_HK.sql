-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_SECTION_premium_HK


CREATE PROCEDURE dbo.usp_load_STG_CBE_SECTION_premium_HK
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
		
				
        /*---- Get latest endorsement number for each policy,rencnt,class ----*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
            DROP TABLE #current_endorsement;
		
        SELECT  RTRIM(LTRIM(policy)) AS policy ,
                class ,
                rencnt ,
                MAX(endcnt) AS endcnt
        INTO    #current_endorsement
        FROM    AW_SRC.premium_hongkong.uwm120
		WHERE	policy not in (SELECT policy from AW_SRC.premium_hongkong.excluded_policies)
				AND ISNULL(deleted_flag, 0) != 1
        GROUP BY policy ,
                class ,
                rencnt;
		
		/* Create dataset to list the facultative and treaty policies in uwm200 
		FNP = Facultative Non Propotional
		TTY = Treaty */

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
                    
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.PolicyCodeType
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN csftq IN ( 'C', 'D', 'F', '' )
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_hongkong.uwm200 ri
                            INNER JOIN AW_SRC.premium_hongkong.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                  WHERE     p.branch IN ('BR','SU')
							AND ISNULL(ri.deleted_flag, 0) != 1
							AND ISNULL(p.deleted_flag, 0) != 1
							AND p.policy not in (SELECT policy from AW_SRC.premium_hongkong.excluded_policies)
                ) AS a
        WHERE   a.is_current = 1;

		/*---- Set Source Key ----*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
        
        DELETE  EDW_Staging.dbo.STG_CBE_Section_premium
        WHERE   source_key = @source_key; 

		/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';
		
		INSERT  INTO EDW_Staging.dbo.STG_CBE_Section_premium
                ( PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate ,
                  source_key
                )
                SELECT  PolicyCode AS PolicyCode ,
                        SectionCode AS SectionCode ,
                        SectionName ,
                        SectionStatus ,
                        SectionType ,
                        SectionStartDate ,
                        @source_key
                FROM    ( SELECT    RTRIM(LTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    ISNULL(RTRIM(LTRIM(p.policy)) + '_'
                                           + CAST(p.rencnt AS VARCHAR(3))
                                           + '_' + LTRIM(RTRIM(bus_c.class)),
                                           '') AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(CASE WHEN poltyp IN ( 'CCA',
                                                              'CCC', 'CCG',
                                                              'CCS' )
                                                       AND ISNULL(p.comdat, '') = ''
                                                  THEN p.trndat
                                                  ELSE p.comdat
                                             END) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    JOIN #current_endorsement bus_c ON ( bus_c.policy = p.policy
                                                              AND bus_c.endcnt = p.endcnt
                                                              AND bus_c.rencnt = p.rencnt
                                                              )
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                          WHERE     NOT EXISTS ( SELECT 1
                                                 FROM   AW_SRC.premium_hongkong.excluded_policies bad
                                                 WHERE  bad.policy = p.policy )
                                    AND ISNULL(p.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName
						  
						  UNION ALL
                          /*-- Facultative Policy RI Code--*/

						  SELECT    'RI_' + RTRIM(LTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + ISNULL(RTRIM(LTRIM(p.policy)) + '_'
                                           + CAST(p.rencnt AS VARCHAR(3))
                                           + '_' + LTRIM(RTRIM(bus_c.class)),
                                           '') AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(CASE WHEN poltyp IN ( 'CCA',
                                                              'CCC', 'CCG',
                                                              'CCS' )
                                                       AND ISNULL(p.comdat, '') = ''
                                                  THEN p.trndat
                                                  ELSE p.comdat
                                             END) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									JOIN #ri_policies ri ON ri.policy = p.policy
															AND ri.rencnt = p.rencnt
                                    JOIN #current_endorsement bus_c ON ( bus_c.policy = p.policy
                                                              AND bus_c.endcnt = p.endcnt
                                                              AND bus_c.rencnt = p.rencnt
                                                              )
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                          WHERE     ri.PolicyCodeType = 'FNP'
									AND NOT EXISTS ( SELECT 1
                                                 FROM   AW_SRC.premium_hongkong.excluded_policies bad
                                                 WHERE  bad.policy = p.policy )
                                    AND ISNULL(p.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName

						  UNION ALL
                          /*-- Treaty Policy RI Code--*/

						  SELECT    'RI_TTY_' + RTRIM(LTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_TTY_' + ISNULL(RTRIM(LTRIM(p.policy)) + '_'
                                           + CAST(p.rencnt AS VARCHAR(3))
                                           + '_' + LTRIM(RTRIM(bus_c.class)),
                                           '') AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(CASE WHEN poltyp IN ( 'CCA',
                                                              'CCC', 'CCG',
                                                              'CCS' )
                                                       AND ISNULL(p.comdat, '') = ''
                                                  THEN p.trndat
                                                  ELSE p.comdat
                                             END) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									JOIN #ri_policies ri ON ri.policy = p.policy
															AND ri.rencnt = p.rencnt
                                    JOIN #current_endorsement bus_c ON ( bus_c.policy = p.policy
                                                              AND bus_c.endcnt = p.endcnt
                                                              AND bus_c.rencnt = p.rencnt
                                                              )
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                          WHERE     ri.PolicyCodeType = 'TTY'
									AND NOT EXISTS ( SELECT 1
                                                 FROM   AW_SRC.premium_hongkong.excluded_policies bad
                                                 WHERE  bad.policy = p.policy )

									AND ISNULL(p.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName
                        ) AS a; 
							
	/*Updating SECTIONSTARTDATE where com date is null for poltyp 'CSV'*/
	--Moved the code to the Insert query considering the performance because of the data volume in HK--
			
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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

