-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_ClaimsSection_premium_LB


CREATE PROCEDURE dbo.usp_load_STG_ClaimsSection_premium_LB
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
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM LABUAN'
        
		DELETE EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_premium WHERE source_key = @source_key 

        INSERT  INTO EDW_Staging..STG_CLM_CBE_ClaimsSection_premium
                SELECT  CASE WHEN cl.loss = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-' + 'X' + '-' + 'X'
                             WHEN cl.loss2 = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-' + 'X'
                             ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                       END AS CLM_CD ,
				       CASE WHEN cl.loss = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + 'X' 
                                  + '-' + 'X' + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem)))
                             WHEN cl.loss2 = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-' + 'X' + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem)))
                            
                             ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem)))
                        END AS SECT_CD ,
                        'Layer' AS SECT_NAME ,
                        '-9999' AS UALN_TYP ,
                        '0' AS PART_GRP_NUM ,
                        '-9999' AS MJR_PART_TYP_CD ,
                        '-9999' AS MJR_PART_TYP ,
                        '0' AS MVMT1_TYP1_LST_MVD_CD ,
                        '0' AS MVMT2_TYP1_LST_MVD_CD ,
                        '0' AS MVMT3_TYP1_LST_MVD_CD ,
                        '-9999' AS AUTH_BY_CD,
						@source_key
                FROM    AW_SRC.premium_labuan.clm100 c
                        JOIN AW_SRC.premium_labuan.Clm120 cl ON c.claim = cl.claim
                        /*LEFT JOIN AW_SRC.premium_labuan.uwm100 p ON AW_SRC.premium_labuan.clm100.policy = p.policy
                                                              AND AW_SRC.premium_labuan.clm100.rencnt = p.rencnt
                                                              AND AW_SRC.premium_labuan.clm100.endcnt = p.endcnt*/
               ;
				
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


