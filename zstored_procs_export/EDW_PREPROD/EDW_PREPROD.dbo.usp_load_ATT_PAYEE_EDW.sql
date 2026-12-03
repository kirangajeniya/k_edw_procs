-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_PAYEE_EDW


CREATE  PROCEDURE [dbo].[usp_load_ATT_PAYEE_EDW]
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
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN

        BEGIN TRY 
		            	
			
/******************************************************************************************************************************************************************/							
		BEGIN TRANSACTION 

				MERGE dbo.ATT_PAYEE_EDW t  Using
				
				(SELECT 
				replace(old_be_id,'$NOOID','P0') as be_id
						,[start_date]
						,[end_date]
						,[be_name]
						,[payee_cd]
						,[payee_legel_nm]
						,[payee_addr_nm]
						,[payee_addr]
						,[payee_addr_ln_1]
						,[payee_addr_ln_2]
						,[payee_addr_ln_3]
						,[payee_addr_ln_4]
						,[payee_addr_ln_5]
						,[payee_reg]
						,[payee_ctry]
						,[payee_st]
						,[payee_post_cd]
						,[payee_fort_500]
						,[payee_naic]
						,[payee_mkt_cap]
						,[payee_ann_rev]
						,[payee_d_and_b]
						,[payee_phone_nbr]
						,[payee_fax_nbr]
						,[payee_sic_cd]
						,[payee_ticker]
						,[payee_am_best_rating],
						  old_be_id
				FROM [cognos].[att_payee]
				WHERE end_date = '12/31/9999'
				AND START_DATE>=@v_last_good_build_date-2 ) s

				On t.be_id=s.Old_Be_ID

				WHEN MATCHED THEN

				UPDATE 
				SET
						[start_date]=s.start_date
						,[end_date]=s.end_date
						,[be_name]=s.be_name
						,[payee_cd]=s.payee_cd
						,[payee_legel_nm]=s.payee_legel_nm
						,[payee_addr_nm]=s.payee_addr_nm
						,[payee_addr]=s.payee_addr
						,[payee_addr_ln_1]=s.payee_addr_ln_1
						,[payee_addr_ln_2]=s.payee_addr_ln_2
						,[payee_addr_ln_3]=s.payee_addr_ln_3
						,[payee_addr_ln_4]=s.payee_addr_ln_4
						,[payee_addr_ln_5]=s.payee_addr_ln_5
						,[payee_reg]=s.payee_reg
						,[payee_ctry]=s.payee_ctry
						,[payee_st]=s.payee_st
						,[payee_post_cd]=s.payee_post_cd
						,[payee_fort_500]=s.payee_fort_500
						,[payee_naic]=s.payee_naic
						,[payee_mkt_cap]=s.payee_mkt_cap
						,[payee_ann_rev]=s.payee_ann_rev
						,[payee_d_and_b]=s.payee_d_and_b
						,[payee_phone_nbr]=s.payee_phone_nbr
						,[payee_fax_nbr]=s.payee_fax_nbr
						,[payee_sic_cd]=s.payee_sic_cd
						,[payee_ticker]=s.payee_ticker
						,[payee_am_best_rating]=s.payee_am_best_rating

				WHEN NOT MATCHED THEN

				INSERT
						([BE_ID]
						,[START_DATE]
						,[END_DATE]
						,[BE_NAME]
						,[PAYEE_CD]
						,[PAYEE_LEGEL_NM]
						,[PAYEE_ADDR_NM]
						,[PAYEE_ADDR]
						,[PAYEE_ADDR_LN_1]
						,[PAYEE_ADDR_LN_2]
						,[PAYEE_ADDR_LN_3]
						,[PAYEE_ADDR_LN_4]
						,[PAYEE_ADDR_LN_5]
						,[PAYEE_REG]
						,[PAYEE_CTRY]
						,[PAYEE_ST]
						,[PAYEE_POST_CD]
						,[PAYEE_FORT_500]
						,[PAYEE_NAIC]
						,[PAYEE_MKT_CAP]
						,[PAYEE_ANN_REV]
						,[PAYEE_D_AND_B]
						,[PAYEE_PHONE_NBR]
						,[PAYEE_FAX_NBR]
						,[PAYEE_SIC_CD]
						,[PAYEE_TICKER]
						,[PAYEE_AM_BEST_RATING])

						Values
						(replace(old_be_id,'$NOOID','P0')
						,[start_date]
						,[end_date]
						,[be_name]
						,[payee_cd]
						,[payee_legel_nm]
						,[payee_addr_nm]
						,[payee_addr]
						,[payee_addr_ln_1]
						,[payee_addr_ln_2]
						,[payee_addr_ln_3]
						,[payee_addr_ln_4]
						,[payee_addr_ln_5]
						,[payee_reg]
						,[payee_ctry]
						,[payee_st]
						,[payee_post_cd]
						,[payee_fort_500]
						,[payee_naic]
						,[payee_mkt_cap]
						,[payee_ann_rev]
						,[payee_d_and_b]
						,[payee_phone_nbr]
						,[payee_fax_nbr]
						,[payee_sic_cd]
						,[payee_ticker]
						,[payee_am_best_rating]);

		delete from [EDW_PREPROD].[dbo].ATT_PAYEE_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].ATT_PAYEE_EDW edw
				where edw.[payee_cd] in (
				SELECT 
					   [payee_cd] 
				  FROM [EDW_PREPROD].[dbo].ATT_PAYEE_EDW
				  where end_date = '12/31/9999' and [payee_cd] <> 'NOOID'
				  group by [payee_cd] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].ATT_PAYEE_EDW x where x.[payee_cd] = edw.[payee_cd] and x.be_id not like 'P%'))

/******************************************************************************************************************************************************************/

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

            SET @v_user_message = 'Error: Loading ATT_PAYEE_EDW failed'
                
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

