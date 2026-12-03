-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_mstr_plcy


CREATE PROCEDURE cognos.usp_load_att_mstr_plcy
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


        MERGE cognos.att_mstr_plcy t
        USING
            ( SELECT   DISTINCT
                        be_id ,
                        mstr_plcy_cd AS code ,
                        CAST (1 AS TINYINT) policy_level ,
                        old_be_id ,
                        NULL AS insert_batch_key ,
                        NULL AS modify_batch_key ,
                        source_key
              FROM      cognos.att_plcy
              WHERE     mstr_plcy_cd NOT IN ( '-9999',
                                              'not classified at this level' )
              UNION ALL
              SELECT    DISTINCT
                        be_id ,
                        plcy_sect_cd AS code ,
                        CAST (2 AS TINYINT) policy_level ,
                        old_be_id ,
                        NULL AS insert_batch_key ,
                        NULL AS modify_batch_key ,
                        source_key
              FROM      cognos.att_plcy_sect
              WHERE     plcy_sect_cd NOT IN ( '-9999',
                                              'not classified at this level' )
              UNION ALL
              SELECT   DISTINCT
                        be_id ,
                        plcy_sect_det_cd AS code ,
                        CAST (3 AS TINYINT) policy_level ,
                        old_be_id ,
                        NULL AS insert_batch_key ,
                        NULL AS modify_batch_key ,
                        source_key
              FROM      cognos.att_plcy_sect_det
              WHERE     plcy_sect_det_cd NOT IN ( '-9999',
                                                  'not classified at this level' )
              UNION ALL
              SELECT   DISTINCT
                        be_id ,
                        cov_cd AS code ,
                        CAST (4 AS TINYINT) policy_level ,
                        old_be_id ,
                        NULL AS insert_batch_key ,
                        NULL AS modify_batch_key ,
                        source_key
              FROM      cognos.att_cov
              WHERE     cov_cd NOT IN ( '-9999',
                                        'not classified at this level' )
            ) AS s
        ON t.policy_level = s.policy_level
            AND t.mstr_plcy_cd = s.code
        WHEN NOT MATCHED THEN
            INSERT ( be_id ,
                     mstr_plcy_cd ,
                     policy_level ,
                     --insert_batch_key ,
                     old_be_id ,
                     source_key
                   )
            VALUES ( s.be_id ,
                     s.code ,
                     s.policy_level ,
                     --s.insert_batch_key ,
                     s.old_be_id ,
                     s.source_key
                   );
				   		
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		UPDATE  EDW_PREPROD.cognos.att_mstr_plcy
        SET     old_be_id = 'P' + CAST(be_id AS VARCHAR(15))
        WHERE   old_be_id IS NULL; 
						
		/*Gather info for etl_controller*/
			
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



