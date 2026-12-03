-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xml_techaccount_log


CREATE   PROC tirs.load_xml_techaccount_log

/*
-- Author: 			VL.Savchuk
-- Date:			Mar 24 2025 
-- Description: 	Loads AW_SRC.tirs.xml_techaccount_log
*/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @v_process_name VARCHAR(100) ,
@v_source_name VARCHAR(75) ,
@v_last_processed_event_id BIGINT ,
@v_max_event_id BIGINT ,
@v_checkpoint BIGINT ,
@v_process_start_datetime DATETIME ,
@v_process_end_datetime DATETIME ,
@v_rows_processed BIGINT ,
@v_data_datetime DATETIME ,
@v_user_message VARCHAR(8000) ,
@v_error INT ,
@v_error_severity INT ,
@v_error_state INT 

SET @v_error = 0
SET @v_process_name = 'load_xml_techaccount_log'
SET @v_source_name = 'AW_STG.tirs.xml_techaccount_log'

SET @v_rows_processed = 0
SET @v_process_start_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = max_processed_event_id
FROM    etl.dbo.etl_controller
WHERE   process_name = @v_process_name

SELECT  @v_data_datetime = data_datetime
FROM    etl.dbo.etl_controller
WHERE   destination_table = @v_source_name

BEGIN TRY
BEGIN TRANSACTION

DECLARE @max_log_key INT;
SELECT @max_log_key = ISNULL(MAX(xml_techaccount_log_key), 0) FROM AW_SRC.tirs.xml_techaccount_log

-- INSERT NEW RECORDS
INSERT INTO AW_SRC.tirs.xml_techaccount_log
(
      [accountingyear]
      ,[accountperioddescription]
      ,[accounttransactiondescription]
      ,[accounttransactiontype]
      ,[amtshareindicator]
      ,[backloadmessagestatus]
      ,[balanceamtitem_type]
      ,[balanceamtitem_amtstatus]
      ,[broker]
      ,[brokerreference]
      ,[cedent]
      ,[cedentreference]
      ,[correctionindicator]
      ,[coverholder]
      ,[coverholderreference]
      ,[creationdate]
      ,[delete_flg]
      ,[explanation]
      ,[groupreference]
      ,[insurer]
      ,[insured]
      ,[itemsingrouptotalcount]
      ,[itemsinsettlementgrouptotalcount]
      ,[letterofcreditreference]
      ,[message_id]
      ,[msg_version]
      ,[originalinsurerorreinsurer]
      ,[originalpolicycedentreference]
      ,[originalpolicycodexnbr]
      ,[originalpolicykumulnbr]
      ,[originalpolicyholder]
      ,[placingexchange]
      ,[paymentmeans]
      ,[receiver]
      ,[referencecurrencyccy]
      ,[reinsurer]
      ,[reinsurertype]
      ,[rpt_ofc_cd]
      ,[sender]
      ,[serviceproviderreference]
      ,[serviceprovidergroupreference]
      ,[serviceprovidergroupitemstotal]
      ,[serviceprovider]
      ,[settlementgroupreference]
      ,[targetcurrency_ccy]
      ,[techaccount_sender]
      ,[techaccount_receiver]
      ,[create_dt]
      ,[touch_dt]
      ,[touch_id]
      ,[uuid]
      ,[xml_techaccount_log_key]
      ,[refcmbrkrref]
      ,[refcmuuid]
      ,[refcmtabrokerref]
      ,[refcmtauuid]
      ,[xml_msg]
      ,[msg_process_status_cd]
      ,[transactionref]
)
SELECT 
      [accountingyear]
      ,[accountperioddescription]
      ,[accounttransactiondescription]
      ,[accounttransactiontype]
      ,[amtshareindicator]
      ,[backloadmessagestatus]
      ,[balanceamtitem_type]
      ,[balanceamtitem_amtstatus]
      ,[broker]
      ,[brokerreference]
      ,[cedent]
      ,[cedentreference]
      ,[correctionindicator]
      ,[coverholder]
      ,[coverholderreference]
      ,[creationdate]
      ,[delete_flg]
      ,[explanation]
      ,[groupreference]
      ,[insurer]
      ,[insured]
      ,[itemsingrouptotalcount]
      ,[itemsinsettlementgrouptotalcount]
      ,[letterofcreditreference]
      ,[message_id]
      ,[msg_version]
      ,[originalinsurerorreinsurer]
      ,[originalpolicycedentreference]
      ,[originalpolicycodexnbr]
      ,[originalpolicykumulnbr]
      ,[originalpolicyholder]
      ,[placingexchange]
      ,[paymentmeans]
      ,[receiver]
      ,[referencecurrencyccy]
      ,[reinsurer]
      ,[reinsurertype]
      ,[rpt_ofc_cd]
      ,[sender]
      ,[serviceproviderreference]
      ,[serviceprovidergroupreference]
      ,[serviceprovidergroupitemstotal]
      ,[serviceprovider]
      ,[settlementgroupreference]
      ,[targetcurrency_ccy]
      ,[techaccount_sender]
      ,[techaccount_receiver]
      ,[create_dt]
      ,[touch_dt]
      ,[touch_id]
      ,[uuid]
      ,[xml_techaccount_log_key]
      ,[refcmbrkrref]
      ,[refcmuuid]
      ,[refcmtabrokerref]
      ,[refcmtauuid]
      ,[xml_msg]
      ,[msg_process_status_cd]
      ,[transactionref]
FROM AW_STG.tirs.xml_techaccount_log STG
WHERE STG.xml_techaccount_log_key > @max_log_key

SET @v_rows_processed = ROWCOUNT_BIG()

/*Collect values for the etl_contoller:*/
SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )

SET @v_process_end_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
	@v_max_event_id)


/*Update etl_controller:*/
EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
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
	ROLLBACK TRANSACTION ;

/*Update etl_controller:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_error = ERROR_NUMBER()
	SET @v_error_severity = ERROR_SEVERITY() ;
	SET @v_error_state = ERROR_STATE() ;

SET @v_user_message = 'Error: Loading '  + @v_process_name
	+ ' data between event range '
	+ ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
	+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .'

EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = @v_user_message,
	@pn_max_processed_event_id = @v_max_event_id

/*Log error in error_log table */
	EXEC etl.dbo.insert_error_log @v_process_name = @v_process_name,
		@user_message = @v_user_message, @status = 0,
		@remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
	SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
	RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH

