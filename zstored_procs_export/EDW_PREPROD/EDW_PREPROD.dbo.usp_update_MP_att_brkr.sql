-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_MP_att_brkr


CREATE PROCEDURE dbo.usp_update_MP_att_brkr 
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
		BEGIN TRANSACTION;

IF EXISTS ( SELECT  *
            FROM    cognos.att_brkr
            WHERE   update_mpd = 1 )
    BEGIN
        BEGIN TRANSACTION;
        UPDATE  mpd
        SET     mpd.BRKR_NAME = a.be_name ,
                mpd.BRKR_ADDR_LN_1 = a.brkr_addr_ln_1 ,
                mpd.BRKR_ADDR_LN_2 = a.brkr_addr_ln_2 ,
                mpd.BRKR_ADDR_LN_3 = a.brkr_addr_ln_3 ,
                mpd.BRKR_ADDR_LN_4 = a.brkr_addr_ln_4 ,
                mpd.BRKR_ADDR_LN_5 = a.brkr_addr_ln_5 ,
                mpd.BRKR_ADDR = a.brkr_addr ,
                mpd.BRKR_ADDR_NM = a.brkr_addr_nm ,
                mpd.BRKR_CD = a.brkr_cd ,
                mpd.BRKR_CTRY = a.brkr_ctry ,
                mpd.BRKR_D_AND_B = a.brkr_d_and_b ,
                mpd.BRKR_FAX_NBR = a.brkr_fax_nbr ,
                mpd.BRKR_FORTUNE_500 = a.brkr_fortune_500 ,
                mpd.BRKR_LEGAL_NM = a.brkr_legal_nm ,
                mpd.BRKR_MKT_CAP = a.brkr_mkt_cap ,
                mpd.BRKR_NAIC = a.brkr_naic ,
                mpd.BRKR_PHONE_NBR = a.brkr_phone_nbr ,
                mpd.BRKR_POSTAL_CD = a.brkr_postal_cd ,
                mpd.BRKR_REG = a.brkr_reg ,
                mpd.BRKR_RPII_FLG = a.brkr_rpii_flg ,
                mpd.BRKR_ST = a.brkr_st ,
                mpd.BROKER_EMAIL = a.broker_email ,
                mpd.BROKER_GENERAL_1 = a.broker_general_1 ,
                mpd.BROKER_GENERAL_2 = a.broker_general_2 ,
                mpd.BROKER_TOTAL_REVENUE = a.broker_total_revenue ,
                modify_datetime = GETDATE()
        FROM    dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN cognos.att_brkr a ON a.old_be_id = mpd.BRKR
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';

        UPDATE  cognos.att_brkr
        SET     update_mpd = 0
        WHERE   update_mpd = 1;
        COMMIT TRANSACTION;
        BEGIN TRANSACTION;
        UPDATE  mpd
        SET     mpd.BRKR_NAME = a.be_name ,
                mpd.BRKR_ADDR_LN_1 = a.brkr_addr_ln_1 ,
                mpd.BRKR_ADDR_LN_2 = a.brkr_addr_ln_2 ,
                mpd.BRKR_ADDR_LN_3 = a.brkr_addr_ln_3 ,
                mpd.BRKR_ADDR_LN_4 = a.brkr_addr_ln_4 ,
                mpd.BRKR_ADDR_LN_5 = a.brkr_addr_ln_5 ,
                mpd.BRKR_ADDR = a.brkr_addr ,
                mpd.BRKR_ADDR_NM = a.brkr_addr_nm ,
                mpd.BRKR_CD = a.brkr_cd ,
                mpd.BRKR_CTRY = a.brkr_ctry ,
                mpd.BRKR_D_AND_B = a.brkr_d_and_b ,
                mpd.BRKR_FAX_NBR = a.brkr_fax_nbr ,
                mpd.BRKR_FORTUNE_500 = a.brkr_fortune_500 ,
                mpd.BRKR_LEGAL_NM = a.brkr_legal_nm ,
                mpd.BRKR_MKT_CAP = a.brkr_mkt_cap ,
                mpd.BRKR_NAIC = a.brkr_naic ,
                mpd.BRKR_PHONE_NBR = a.brkr_phone_nbr ,
                mpd.BRKR_POSTAL_CD = a.brkr_postal_cd ,
                mpd.BRKR_REG = a.brkr_reg ,
                mpd.BRKR_RPII_FLG = a.brkr_rpii_flg ,
                mpd.BRKR_ST = a.brkr_st ,
                mpd.BROKER_EMAIL = a.broker_email ,
                mpd.BROKER_GENERAL_1 = a.broker_general_1 ,
                mpd.BROKER_GENERAL_2 = a.broker_general_2 ,
                mpd.BROKER_TOTAL_REVENUE = a.broker_total_revenue ,
                modify_datetime = GETDATE()
        FROM    dbo.MAP_POLICY_RI mpd
                INNER JOIN cognos.att_brkr a ON a.old_be_id = mpd.BRKR
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';
 
        COMMIT TRANSACTION;
         
        UPDATE  mpd
        SET     mpd.BRKR_NAME = a.be_name ,
                mpd.BRKR_ADDR_LN_1 = a.brkr_addr_ln_1 ,
                mpd.BRKR_ADDR_LN_2 = a.brkr_addr_ln_2 ,
                mpd.BRKR_ADDR_LN_3 = a.brkr_addr_ln_3 ,
                mpd.BRKR_ADDR_LN_4 = a.brkr_addr_ln_4 ,
                mpd.BRKR_ADDR_LN_5 = a.brkr_addr_ln_5 ,
                mpd.BRKR_ADDR = a.brkr_addr ,
                mpd.BRKR_ADDR_NM = a.brkr_addr_nm ,
                mpd.BRKR_CD = a.brkr_cd ,
                mpd.BRKR_CTRY = a.brkr_ctry ,
                mpd.BRKR_D_AND_B = a.brkr_d_and_b ,
                mpd.BRKR_FAX_NBR = a.brkr_fax_nbr ,
                mpd.BRKR_FORTUNE_500 = a.brkr_fortune_500 ,
                mpd.BRKR_LEGAL_NM = a.brkr_legal_nm ,
                mpd.BRKR_MKT_CAP = a.brkr_mkt_cap ,
                mpd.BRKR_NAIC = a.brkr_naic ,
                mpd.BRKR_PHONE_NBR = a.brkr_phone_nbr ,
                mpd.BRKR_POSTAL_CD = a.brkr_postal_cd ,
                mpd.BRKR_REG = a.brkr_reg ,
                mpd.BRKR_RPII_FLG = a.brkr_rpii_flg ,
                mpd.BRKR_ST = a.brkr_st ,
                mpd.BROKER_EMAIL = a.broker_email ,
                mpd.BROKER_GENERAL_1 = a.broker_general_1 ,
                mpd.BROKER_GENERAL_2 = a.broker_general_2 ,
                mpd.BROKER_TOTAL_REVENUE = a.broker_total_revenue ,
                modify_datetime = GETDATE()
        FROM    cognos.map_policy_direct mpd
                INNER JOIN cognos.att_brkr a ON a.be_id = mpd.BRKR
        WHERE   a.update_mpd = 1
                AND a.end_date = '9999-12-31';

        UPDATE  cognos.att_brkr
        SET     update_mpd = 0
        WHERE   update_mpd = 1;
       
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

            SET @v_user_message = 'Error: dbo.usp_update_MP_att_brkr  between '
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
	

