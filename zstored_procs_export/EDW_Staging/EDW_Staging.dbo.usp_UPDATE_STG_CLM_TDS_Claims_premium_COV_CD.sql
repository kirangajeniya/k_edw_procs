-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_UPDATE_STG_CLM_TDS_Claims_premium_COV_CD


CREATE PROCEDURE dbo.usp_UPDATE_STG_CLM_TDS_Claims_premium_COV_CD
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

        SET ANSI_WARNINGS OFF;


 --Create a Coverage Code patch for the old migrated claims whose itemno/riskgo does not align with uw tables--
 /* Singapore*/
	     IF EXISTS ( SELECT *
                     FROM   tempdb.dbo.sysobjects
                     WHERE  id = OBJECT_ID('TEMPDB.DBO.#MigratedClaimsSG') )
            DROP TABLE #MigratedClaimsSG;

         SELECT  DISTINCT
                CLM_CD ,
                CoverageCode
         INTO   #MigratedClaimsSG
         FROM   ( SELECT    c.claim ,
                            CASE WHEN cr.loss = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-' + 'X' + '-' + 'X'
                                 WHEN cr.loss2 = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss)))
                                      + '-' + 'X'
                                 ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss2)))
                            END AS CLM_CD ,
                            cov.CoverageCode ,
                            RANK() OVER ( PARTITION BY cov.PolicyCode ORDER BY cov.CoverageCode ) AS initial_coveragecode
                  FROM      AW_SRC.premium_singapore.clm100 c
                            INNER JOIN AW_SRC.premium_singapore.Clm120 cr ON cr.claim = c.claim
                            LEFT JOIN AW_SRC.premium_singapore.uwm130 i ON i.policy = c.policy
                                                              AND i.rencnt = c.rencnt
                                                              AND i.endcnt = c.endcnt
                                                              AND i.riskgp = c.riskgp
                                                              AND i.riskno = c.riskno
                                                              AND i.itemno = cr.itemno
                            LEFT JOIN EDW_Staging.dbo.STG_CBE_Coverage_premium cov ON cov.PolicyCode = c.policy
                                                              + '_'
                                                              + CAST(c.rencnt AS VARCHAR(3))
                  WHERE     i.itemno IS NULL
                            AND c.losdat <= '2001-12-31'
                ) a
         WHERE  a.initial_coveragecode = 1;

        --Update those claim tds records with a relevant Coverage code from Staging table--
         UPDATE ct
         SET    ct.DIRECT_COV_CD = mc.CoverageCode
         FROM   EDW_Staging.dbo.STG_CLM_TDS_Claims_premium ct
                INNER JOIN #MigratedClaimsSG mc ON mc.CLM_CD = ct.CLM_CD
         WHERE  NOT EXISTS ( SELECT 1
                             FROM   EDW_Staging.dbo.STG_CBE_Coverage_premium cov
                             WHERE  cov.source_key = 5
                                    AND cov.CoverageCode = ct.DIRECT_COV_CD );
/*HongKong*/
 IF EXISTS ( SELECT *
                     FROM   tempdb.dbo.sysobjects
                     WHERE  id = OBJECT_ID('TEMPDB.DBO.#MigratedClaimsHK') )
            DROP TABLE #MigratedClaimsHK;

         SELECT  DISTINCT
                CLM_CD ,
                CoverageCode
         INTO   #MigratedClaimsHK
         FROM   ( SELECT    c.claim ,
                            CASE WHEN cr.loss = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-' + 'X' + '-' + 'X'
                                 WHEN cr.loss2 = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss)))
                                      + '-' + 'X'
                                 ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(cr.loss2)))
                            END AS CLM_CD ,
                            cov.CoverageCode ,
                            RANK() OVER ( PARTITION BY cov.PolicyCode ORDER BY cov.CoverageCode ) AS initial_coveragecode
                  FROM      AW_SRC.premium_hongkong.clm100 c
                            INNER JOIN AW_SRC.premium_hongkong.Clm120 cr ON cr.claim = c.claim
                            LEFT JOIN  AW_SRC.premium_hongkong.uwm130 i ON i.policy = c.policy
                                                              AND i.rencnt = c.rencnt
                                                              AND i.endcnt = c.endcnt
                                                              AND i.riskgp = c.riskgp
                                                              AND i.riskno = c.riskno
                                                              AND i.itemno = cr.itemno
                            LEFT JOIN EDW_Staging.dbo.STG_CBE_Coverage_premium cov ON cov.PolicyCode = c.policy
                                                              + '_'
                                                              + CAST(c.rencnt AS VARCHAR(3))
                  WHERE     i.itemno IS NULL                           
                ) a
         WHERE  a.initial_coveragecode = 1;

        --Update those claim tds records with a relevant Coverage code from Staging table--
         UPDATE ct
         SET    ct.DIRECT_COV_CD = mc.CoverageCode
         FROM   EDW_Staging.dbo.STG_CLM_TDS_Claims_premium ct
                INNER JOIN #MigratedClaimsHK mc ON mc.CLM_CD = ct.CLM_CD
         WHERE  NOT EXISTS ( SELECT 1
                             FROM   EDW_Staging.dbo.STG_CBE_Coverage_premium cov
                             WHERE  cov.source_key = 7
                                    AND cov.CoverageCode = ct.DIRECT_COV_CD );
/*----------------------------------------------------------------------------------------------------------------------------------------*/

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
