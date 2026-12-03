-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_BRKR_EDW


CREATE  PROCEDURE [dbo].[usp_load_ATT_BRKR_EDW]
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
	

		MERGE [dbo].[ATT_BRKR_EDW] t USING
						(SELECT   replace(old_be_id,'$NOOID','P0') as be_id
						,[start_date]
						,[end_date]
						,[be_name]
						,[brkr_cd]
						,[broker_general_1]
						,[broker_general_2]
						,[broker_total_revenue]
						,[brkr_addr_ln_5]
						,[brkr_addr_ln_1]
						,[brkr_rpii_flg]
						,[brkr_addr_ln_2]
						,[brkr_addr_ln_3]
						,[brkr_addr_ln_4]
						,[brkr_reg]
						,[brkr_ctry]
						,[brkr_naic]
						,[brkr_legal_nm]
						,[brkr_addr]
						,[brkr_postal_cd]
						,[brkr_phone_nbr]
						,[brkr_fax_nbr]
						,[brkr_am_best]
						,[brkr_fortune_500]
						,[brkr_mkt_cap]
						,[brkr_ann_rev]
						,[brkr_ticker]
						,[brkr_d_and_b]
						,[brkr_st]
						,[brkr_addr_nm]
						,[broker_email]
						,[broker_zone]
						,[drbrokertype]
						,[drbrokerdesignation]
						,[drpartnertype]
						,[broker_type_code]
						,[broker_type]
						,[role]
						,[role_description]
						,a.Old_be_ID
				  FROM [cognos].[att_brkr] a
				  WHERE a.END_DATE = '12-31-9999'
				  AND a.START_DATE>=@v_last_good_build_date-2) as S
				  on t.be_id=s.Old_Be_ID

				 WHEN MATCHED 
				THEN

				Update
				SET 
				[start_date]=s.start_date
						,[end_date]=s.end_date
						,[be_name]=s.be_name
						,[brkr_cd]=s.brkr_cd
						,[broker_general_1]=s.broker_general_1
						,[broker_general_2]=s.broker_general_2
						,[broker_total_revenue]=s.broker_total_revenue
						,[brkr_addr_ln_5]=s.brkr_addr_ln_5
						,[brkr_addr_ln_1]=s.brkr_addr_ln_1
						,[brkr_rpii_flg]=s.brkr_rpii_flg
						,[brkr_addr_ln_2]=s.brkr_addr_ln_2
						,[brkr_addr_ln_3]=s.brkr_addr_ln_3
						,[brkr_addr_ln_4]=s.brkr_addr_ln_4
						,[brkr_reg]=s.brkr_reg
						,[brkr_ctry]=s.brkr_ctry
						,[brkr_naic]=s.brkr_naic
						,[brkr_legal_nm]=s.brkr_legal_nm
						,[brkr_addr]=s.brkr_addr
						,[brkr_postal_cd]=s.brkr_postal_cd
						,[brkr_phone_nbr]=s.brkr_phone_nbr
						,[brkr_fax_nbr]=s.brkr_fax_nbr
						,[brkr_am_best]=s.brkr_am_best
						,[brkr_fortune_500]=s.brkr_fortune_500
						,[brkr_mkt_cap]=s.brkr_mkt_cap
						,[brkr_ann_rev]=s.brkr_ann_rev
						,[brkr_ticker]=s.brkr_ticker
						,[brkr_d_and_b]=s.brkr_d_and_b
						,[brkr_st]=s.brkr_st
						,[brkr_addr_nm]=s.brkr_addr_nm
						,[broker_email]=s.broker_email
						,[broker_zone]=s.broker_zone
						,[drbrokertype]=s.drbrokertype
						,[drbrokerdesignation]=s.drbrokerdesignation
						,[drpartnertype]=s.drpartnertype
						,[broker_type_code]=s.broker_type_code
						,[broker_type]=s.broker_type
						,[role]=s.[role]
						,[role_description]=s.role_description

			WHEN	NOT MATCHED 
			THEN
			INSERT 	
			([BE_ID]
			,[START_DATE]
			,[END_DATE]
			,[BE_NAME]
			,[BRKR_CD]
			,[BROKER_GENERAL_1]
			,[BROKER_GENERAL_2]
			,[BROKER_TOTAL_REVENUE]
			,[BRKR_ADDR_LN_5]
			,[BRKR_ADDR_LN_1]
			,[BRKR_RPII_FLG]
			,[BRKR_ADDR_LN_2]
			,[BRKR_ADDR_LN_3]
			,[BRKR_ADDR_LN_4]
			,[BRKR_REG]
			,[BRKR_CTRY]
			,[BRKR_NAIC]
			,[BRKR_LEGAL_NM]
			,[BRKR_ADDR]
			,[BRKR_POSTAL_CD]
			,[BRKR_PHONE_NBR]
			,[BRKR_FAX_NBR]
			,[BRKR_AM_BEST]
			,[BRKR_FORTUNE_500]
			,[BRKR_MKT_CAP]
			,[BRKR_ANN_REV]
			,[BRKR_TICKER]
			,[BRKR_D_AND_B]
			,[BRKR_ST]
			,[BRKR_ADDR_NM]
			,[BROKER_EMAIL]
			,[BROKER_ZONE]
			,[DRBROKERTYPE]
			,[DRBROKERDESIGNATION]
			,[DRPARTNERTYPE]
			,[broker_type_code]
			,[broker_type]
			,[role]
			,[role_description])

			Values
						(replace(old_be_id,'$NOOID','P0') 
						,[start_date]
						,[end_date]
						,[be_name]
						,[brkr_cd]
						,[broker_general_1]
						,[broker_general_2]
						,[broker_total_revenue]
						,[brkr_addr_ln_5]
						,[brkr_addr_ln_1]
						,[brkr_rpii_flg]
						,[brkr_addr_ln_2]
						,[brkr_addr_ln_3]
						,[brkr_addr_ln_4]
						,[brkr_reg]
						,[brkr_ctry]
						,[brkr_naic]
						,[brkr_legal_nm]
						,[brkr_addr]
						,[brkr_postal_cd]
						,[brkr_phone_nbr]
						,[brkr_fax_nbr]
						,[brkr_am_best]
						,[brkr_fortune_500]
						,[brkr_mkt_cap]
						,[brkr_ann_rev]
						,[brkr_ticker]
						,[brkr_d_and_b]
						,[brkr_st]
						,[brkr_addr_nm]
						,[broker_email]
						,[broker_zone]
						,[drbrokertype]
						,[drbrokerdesignation]
						,[drpartnertype]
						,[broker_type_code]
						,[broker_type]
						,[role]
						,[role_description]);

		-- Delete any duplicate brokers created for edw2 that already exists from edw1 build
		delete from [EDW_PREPROD].[dbo].[ATT_BRKR_EDW] where be_id in (
				select be_id from [EDW_PREPROD].[dbo].[ATT_BRKR_EDW] edw
				where edw.[BRKR_CD] in (
				SELECT 
					   [BRKR_CD] 
				  FROM [EDW_PREPROD].[dbo].[ATT_BRKR_EDW]
				  where end_date = '12/31/9999' and [BRKR_CD] <> 'NOOID'
				  group by [BRKR_CD] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].[ATT_BRKR_EDW] x where x.[BRKR_CD] = edw.[BRKR_CD] and x.be_id not like 'P%'))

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

            SET @v_user_message = 'Error: Loading ATT_BRKR_EDW table failed'
                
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
	
