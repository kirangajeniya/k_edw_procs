-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_MAP_PARTICIPANT_EDW


CREATE PROCEDURE [dbo].[usp_load_MAP_PARTICIPANT_EDW]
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
        @v_object_name VARCHAR(50) ,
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

		Merge dbo.MAP_PARTICIPANT_EDW t Using
			(		SELECT 
					   old_be_id as BE_ID
					  ,[start_date]
					  ,[end_date]
					  ,old_be_id AS PART
					  ,[be_name] AS PART_NAME
					  ,[part_cd]
					  ,[part_reg]
					  ,[part_ctry]
					  ,[part_st]
					  ,[part_naic]
					  ,[part_legal_nm]
					  ,[part_addr_nm]
					  ,[part_addr]
					  ,[part_postal_cd]
					  ,[part_fortune_500]
					  ,[part_mkt_cap]
					  ,[part_ann_rev]
					  ,[part_d_and_b]
					  ,[part_phone_ner]
					  ,[partt_fax_nbr]
					  ,[part_ticker]
					  ,[part_am_best]
				      ,[old_be_id]
				  FROM [cognos].[att_part] a
				WHERE end_date = '9999-12-31'
				AND START_DATE>=@v_last_good_build_date-2) s
				ON t.be_id=s.Old_Be_ID

		WHEN MATCHED 
			THEN
			Update
			Set 
				  [START_DATE] = s.[start_date],
				  [END_DATE] = s.[end_date],
				  [PART] = s.PART,
				  [PART_NAME] = s.PART_NAME,
				  [PART_CD] = s.[part_cd],
				  [PART_CTRY] = s.[part_ctry],
				  [PART_MKT_CAP] = s.[part_mkt_cap],
				  [PART_ADDR_NM] = s.[part_addr_nm],
				  [PART_NAIC] = s.[part_naic],
				  [PARTT_FAX_NBR] = s.[partt_fax_nbr],
				  [PART_ST] = s.[part_st],
				  [PART_ADDR] = s.[part_addr],
				  [PART_D_AND_B] = s.[part_d_and_b],
				  [PART_REG] = s.[part_reg],
				  [PART_ANN_REV] = s.[part_ann_rev],
				  [PART_AM_BEST] = s.[part_am_best],
				  [PART_FORTUNE_500] = s.[part_fortune_500],
				  [PART_POSTAL_CD] = s.[part_postal_cd],
				  [PART_LEGAL_NM] = s.[part_legal_nm],
				  [PART_PHONE_NER] = s.[part_phone_ner],
				  [PART_TICKER] = s.[part_ticker]

		WHEN NOT MATCHED THEN

				INSERT 
				(  [BE_ID]
				  ,[START_DATE]
				  ,[END_DATE]
				  ,[PART]
				  ,[PART_NAME]
				  ,[PART_CD]
				  ,[PART_CTRY]
				  ,[PART_MKT_CAP]
				  ,[PART_ADDR_NM]
				  ,[PART_NAIC]
				  ,[PARTT_FAX_NBR]
				  ,[PART_ST]
				  ,[PART_ADDR]
				  ,[PART_D_AND_B]
				  ,[PART_REG]
				  ,[PART_ANN_REV]
				  ,[PART_AM_BEST]
				  ,[PART_FORTUNE_500]
				  ,[PART_POSTAL_CD]
				  ,[PART_LEGAL_NM]
				  ,[PART_PHONE_NER]
				  ,[PART_TICKER]
				)
				Values
				(  BE_ID,
				  [start_date],
				  [end_date],
				  [PART],
				  [PART_NAME],
				  [part_cd],
				  [part_ctry],
				  [part_mkt_cap],
				  [part_addr_nm],
				  [part_naic],
				  [partt_fax_nbr],
				  [part_st],
				  [part_addr],
				  [part_d_and_b],
				  [part_reg],
				  [part_ann_rev],
				  [part_am_best],
				  [part_fortune_500],
				  [part_postal_cd],
				  [part_legal_nm],
				  [part_phone_ner],
				  [part_ticker]);

		delete from [EDW_PREPROD].[dbo].MAP_PARTICIPANT_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].MAP_PARTICIPANT_EDW edw
				where edw.[part_cd] in (
				SELECT 
					   [part_cd] 
				  FROM [EDW_PREPROD].[dbo].MAP_PARTICIPANT_EDW
				  where end_date = '12/31/9999' and [part_cd] <> 'NOOID'
				  group by [part_cd] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].MAP_PARTICIPANT_EDW x where x.[part_cd] = edw.[part_cd] and x.be_id not like 'P%'))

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

            SET @v_user_message = 'Error: Loading [MAP_PARTICIPANT_EDW]tables failed'
                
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

