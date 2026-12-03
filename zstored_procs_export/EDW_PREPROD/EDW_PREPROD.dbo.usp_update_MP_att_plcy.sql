-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_MP_att_plcy


CREATE PROCEDURE dbo.usp_update_MP_att_plcy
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

	-- This key is used as temporary mark to run Openbox mini-build on dw-dev
	--
	DECLARE @finishKey INT
	SET @finishKey = CASE WHEN @@SERVERNAME = 'AWCHDEDWSQL01' /*AWCHDEDWSQL01 = DW-DEV*/ OR @@SERVERNAME = 'AWNJTEDWETL02' /*AWNJTEDWETL02 = DEV JOB EXEC SERVER*/ THEN 1 ELSE 11 END
	SELECT @@SERVERNAME, @finishKey

    BEGIN

        BEGIN TRY 
		 BEGIN TRANSACTION;
      IF EXISTS ( SELECT  *
            FROM    cognos.att_plcy
            WHERE   update_mpd = 1 
            AND source_key = @finishKey
            )
    BEGIN
	    BEGIN TRANSACTION;
        UPDATE  mpd
        SET     mpd.PLCY_ENDRSMNT_NUM = a.PLCY_ENDRSMNT_NUM ,
                mpd.PLCY_NBR = a.PLCY_NBR ,
                mpd.PLCY_RENEW_OF = a.PLCY_RENEW_OF ,
                mpd.LAST_UPDT_DT = a.LAST_UPDT_DT ,
                mpd.AWAC_PCT_SHARE = a.AWAC_PCT_SHARE ,
                mpd.COMM_P_1 = a.COMM_P_1 ,
                mpd.INCEPT__1 = a.INCEPT__1 ,
                mpd.EXP__1 = a.EXP__1 ,
                mpd.WRTTN_DT = a.WRTTN_DT ,
                mpd.RECVD_DT = a.RECVD_DT ,
                mpd.BOUND_DT = a.BOUND_DT ,
                mpd.QUOTE_DT = a.QUOTE_DT ,
                mpd.PENDLIT_DT = a.PENDLIT_DT ,
                mpd.PLCY_CD = a.PLCY_CD ,
                mpd.UW__1 = a.UW__1 ,
                mpd.PLCY_ADMITTED_FLAG = a.PLCY_ADMITTED_FLAG ,
                modify_datetime = GETDATE()
        FROM    dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN cognos.att_plcy a ON a.old_be_id = mpd.PLCY
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';
 
        COMMIT TRANSACTION;
		   BEGIN TRANSACTION;
        UPDATE  mpd
        SET     mpd.PLCY_ENDRSMNT_NUM = a.PLCY_ENDRSMNT_NUM ,
                mpd.PLCY_NBR = a.PLCY_NBR ,
                mpd.PLCY_RENEW_OF = a.PLCY_RENEW_OF ,
                mpd.LAST_UPDT_DT = a.LAST_UPDT_DT ,
                mpd.AWAC_PCT_SHARE = a.AWAC_PCT_SHARE ,
                mpd.COMM_P_1 = a.COMM_P_1 ,
                mpd.INCEPT__1 = a.INCEPT__1 ,
                mpd.EXP__1 = a.EXP__1 ,
                mpd.WRTTN_DT = a.WRTTN_DT ,
                mpd.RECVD_DT = a.RECVD_DT ,
                mpd.BOUND_DT = a.BOUND_DT ,
                mpd.QUOTE_DT = a.QUOTE_DT ,
                mpd.PENDLIT_DT = a.PENDLIT_DT ,
                mpd.PLCY_CD = a.PLCY_CD ,
                mpd.UW__1 = a.UW__1 ,
                mpd.PLCY_ADMITTED_FLAG = a.PLCY_ADMITTED_FLAG ,
                modify_datetime = GETDATE()
        FROM    dbo.MAP_POLICY_ri mpd
                INNER JOIN cognos.att_plcy a ON a.old_be_id = mpd.PLCY
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';
 
        COMMIT TRANSACTION;
        BEGIN TRANSACTION;
        UPDATE  mpd
        SET     mpd.PLCY_ENDRSMNT_NUM = a.PLCY_ENDRSMNT_NUM ,
                mpd.PLCY_NBR = a.PLCY_NBR ,
                mpd.PLCY_RENEW_OF = a.PLCY_RENEW_OF ,
                mpd.LAST_UPDT_DT = a.LAST_UPDT_DT ,
                mpd.AWAC_PCT_SHARE = a.AWAC_PCT_SHARE ,
                mpd.COMM_P_1 = a.COMM_P_1 ,
                mpd.INCEPT__1 = a.INCEPT__1 ,
                mpd.EXP__1 = a.EXP__1 ,
                mpd.WRTTN_DT = a.WRTTN_DT ,
                mpd.RECVD_DT = a.RECVD_DT ,
                mpd.BOUND_DT = a.BOUND_DT ,
                mpd.QUOTE_DT = a.QUOTE_DT ,
                mpd.PENDLIT_DT = a.PENDLIT_DT ,
                mpd.PLCY_CD = a.PLCY_CD ,
                mpd.UW__1 = a.UW__1 ,
                mpd.PLCY_ADMITTED_FLAG = a.PLCY_ADMITTED_FLAG ,
                modify_datetime = GETDATE()
        FROM    cognos.MAP_POLICY_DIRECT mpd
                INNER JOIN cognos.att_plcy a ON a.be_id = mpd.PLCY
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';

        UPDATE  cognos.att_plcy
        SET     update_mpd = 0
        WHERE   update_mpd = 1;
         
        COMMIT TRANSACTION;
    END; 

   
		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = COUNT(*)
            FROM    EDW_PREPROD.cognos.att_ACCT_BRCH (NOLOCK)
            WHERE   start_date >= @v_process_start_datetime
                    OR end_date >= @v_process_start_datetime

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

            SET @v_user_message = 'Error: Updating dbo.MAP_POLICY_DIRECT between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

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
	

