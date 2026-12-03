-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_acct_mstr_edw


CREATE PROCEDURE dbo.usp_load_map_acct_mstr_edw
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 
				
				--Not truncating this table as a whole, because we are not sure how the old acct mstr records are sourced--
				--hence only cleaning up the edw2 acct mstr records and inserting latest records from cognos table--

				DELETE	EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW 
				WHERE	BE_ID IN (SELECT old_be_id FROM EDW_PREPROD.cognos.att_acct_mstr WHERE old_be_id LIKE 'P%');
				
				INSERT INTO dbo.MAP_ACCT_MSTR_EDW
				        ( 	BE_ID ,
							START_DATE ,
							END_DATE ,
							ACCT_BRCH ,
							ACCT_BRCH_NAME ,
							ACCT_BRCH_CD ,
							MJR_AC_TYPE ,
							MJR_AC_TYPE_NAME ,
							MJR_AC_TYPE_CD ,
							MNR_AC_TYPE ,
							MNR_AC_TYPE_NAME ,
							MNR_AC_TYPE_CD ,
							ACCT_MSTR ,
							ACCT_MSTR_NAME ,
							ACCT_MSTR_CD ,
							SUB_ACCT_CD ,
							ACCT_CD
				        )
				SELECT  	am.old_be_id AS be_id ,
							am.START_DATE ,
							am.END_DATE ,
							b.old_be_id AS ACCT_BRCH ,
							b.be_name AS ACCT_BRCH_NAME ,
							am.acct_brch AS ACCT_BRCH_CD ,
							mj.old_be_id AS MJR_AC_TYPE ,
							mj.be_name AS MJR_AC_TYPE_NAME ,
							am.mjr_ac_type AS MJR_AC_TYPE_CD ,
							mn.old_be_id AS MNR_AC_TYPE ,
							mn.be_name AS MNR_AC_TYPE_NAME ,
							am.mnr_ac_type AS MNR_AC_TYPE_CD ,
							am.acct_mstr_cd AS ACCT_MSTR ,
							am.be_name AS ACCT_MSTR_NAME ,
							am.acct_mstr_cd AS ACCT_MSTR_CD , --Joins with the Genius Map table
							am.sub_acct_cd AS SUB_ACCT_CD ,
							am.acct_cd AS ACCT_CD
				FROM    	cognos.att_acct_mstr am
							LEFT JOIN cognos.att_acct_brch b ON b.acct_brch_cd = am.acct_brch AND b.end_date = '12-31-9999'
							LEFT JOIN cognos.att_mjr_ac_type mj ON mj.mjr_ac_type_cd = am.mjr_ac_type AND mj.end_date = '12-31-9999'
							LEFT JOIN cognos.att_mnr_ac_type mn ON mn.mnr_ac_type_cd = am.mnr_ac_type AND mn.end_date = '12-31-9999'
				WHERE   
							am.old_be_id LIKE 'P%'
							and am.END_DATE = '12-31-9999'
							AND NOT EXISTS (SELECT 1 FROM [dbo].MAP_ACCT_MSTR_EDW map WHERE map.ACCT_MSTR = am.acct_mstr_cd COLLATE SQL_Latin1_General_CP1_CI_AS)


		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
       END TRY

	   BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	
