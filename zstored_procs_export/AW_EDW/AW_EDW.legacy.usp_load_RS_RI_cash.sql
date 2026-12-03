-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_RI_cash


/*
SELECT COUNT(*)
FROM edw_preprod.whsusr.RS_RI_Cash tds
JOIN edw_preprod.dbo.map_contract mce
ON tds.CONTRACT_OID = mce.be_id
--WHERE mce.PLCY_SRC = 'OPENBOX'  -- 2,242
WHERE mce.PLCY_SRC = 'TIRS'  -- 3,179,879
*/
--exec [AW_EDW].[legacy].[usp_load_RS_RI_cash]

CREATE PROCEDURE [legacy].usp_load_RS_RI_cash
AS 

----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 07 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_RI_Cash
-- TAP 03/07/2013 - Change to truncate table and insert into for RS_RI_Cash
-- RMG 25/09/2023 - Change to only operate on TIRS data as part of OB EDW2 integration

----------------------------------------------------------------------------'  

    SET NOCOUNT ON  
    SET XACT_ABORT ON  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT   
  
    SET @vn_error = 0  
    SET @vs_process_name = 'legacy.usp_load_RS_RI_Cash'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

	ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_RI_Cash DISABLE
	
    BEGIN TRY  

        BEGIN TRANSACTION  
  
        --TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_RI_Cash
		DELETE tds
        FROM EDW_PREPROD.WHSUSR.RS_RI_Cash tds
        JOIN edw_preprod.dbo.map_contract mce
        ON tds.CONTRACT_OID = mce.be_id
        WHERE mce.PLCY_SRC = 'TIRS'  -- 10,214,928
		AND mce.END_DATE = '9999-12-31 00:00:00.000'

		INSERT INTO EDW_PREPROD.WHSUSR.RS_RI_Cash
				   (
				  RECON_OID, CONTRACT_OID, TIRS_CASH_PRD_CLSD_DAY__O, TIRS_CASH_PRD_BOOK_ITEM_D, TIRS_CASH_RECON_CRTD_DT_D
				  , TIRS_CASH_RECON_REV_DT_DA, TIRS_ORIG_TIRS_ORIG_CURR_, TIRS_SETT_TIRS_ORIG_CURR_, TRANSACTION_DATE
				  , TRANSACTION_REFERENCE, CashRecvdCode, SettExchngRate, GRSS_APPL_AMT_UNITS, NET_APPL_AMT_UNITS
				  , WRTOFF_AMT_UNITS, GRSS_APPL_AMT, NET_APPL_AMT, WRTOFF_AMT, GRSS_APPL_A_1, NET_APPL_A_1, WRTOFF_A_1
				  , NET_APPLD_AMT_SETT
			)
			
			Select

			K0.RECON_OID As RECON_OID,

			K0.CONTRACT_OID As CONTRACT_OID,

			K0.TIRS_CASH_PRD_CLSD_DAY__O As TIRS_CASH_PRD_CLSD_DAY__O,

			K0.TIRS_CASH_PRD_BOOK_ITEM_D As TIRS_CASH_PRD_BOOK_ITEM_D,

			K0.TIRS_CASH_RECON_CRTD_DT_D As TIRS_CASH_RECON_CRTD_DT_D,

			K0.TIRS_CASH_RECON_REV_DT_DA As TIRS_CASH_RECON_REV_DT_DA,

			K0.TIRS_ORIG_TIRS_ORIG_CURR_ As TIRS_ORIG_TIRS_ORIG_CURR_,

			K0.TIRS_SETT_TIRS_ORIG_CURR_ As TIRS_SETT_TIRS_ORIG_CURR_,

			K0.TRANSACTION_DATE As TRANSACTION_DATE,

			K0.TRANSACTION_REFERENCE As TRANSACTION_REFERENCE,

			K0.CashRecvdCode As CashRecvdCode,

			K0.SettExchngRate As SettExchngRate,

			K0.GRSS_APPL_AMT_UNITS As GRSS_APPL_AMT_UNITS,

			K0.NET_APPL_AMT_UNITS As NET_APPL_AMT_UNITS,

			K0.WRTOFF_AMT_UNITS As WRTOFF_AMT_UNITS,

			Sum( K0.GRSS_APPL_AMT ) As GRSS_APPL_AMT,

			Sum( K0.NET_APPL_AMT ) As NET_APPL_AMT,

			Sum( K0.WRTOFF_AMT ) As WRTOFF_AMT,

			Sum( K0.GRSS_APPL_A_1 ) As GRSS_APPL_A_1,

			Sum( K0.NET_APPL_A_1 ) As NET_APPL_A_1,

			Sum( K0.WRTOFF_A_1 ) As WRTOFF_A_1,

			Sum( K0.NET_APPLD_AMT_SETT ) As NET_APPLD_AMT_SETT

From
(
Select

			K0.CASH_RECONCILIATION As RECON_OID,

			K0.CONTRACT As CONTRACT_OID,

			K0.TIRS_CASH_PERIOD_CLOSED_D As TIRS_CASH_PRD_CLSD_DAY__O,

			K0.TIRS_CASH_PERIOD_OF_BOOKE As TIRS_CASH_PRD_BOOK_ITEM_D,

			K0.TIRS_CASH_RECON_CREATE_DA As TIRS_CASH_RECON_CRTD_DT_D,

			K0.TIRS_CASH_RECON_LAST_REVI As TIRS_CASH_RECON_REV_DT_DA,

			K0.TIRS_ORIG_TIRS_ORIGINAL_C As TIRS_ORIG_TIRS_ORIG_CURR_,

			K0.TIRS_SETT_TIRS_ORIGINAL_C1 As TIRS_SETT_TIRS_ORIG_CURR_,

			K0.TRANSACTION_DATE As TRANSACTION_DATE,

			K0.TRANSACTION_REF As TRANSACTION_REFERENCE,

			K0.CashRecvdCode As CashRecvdCode,

			K0.SettExchngRate As SettExchngRate,

			K2.BE_NAME As GRSS_APPL_AMT_UNITS,

			K3.BE_NAME As NET_APPL_AMT_UNITS,

			K4.BE_NAME As WRTOFF_AMT_UNITS,

			Sum( K0.GROSS_APPLIED_AMOUNT * K5.EXCHANGE_RATE ) As GRSS_APPL_AMT,

			Sum( K0.NET_APPLIED_AMOUNT * K6.EXCHANGE_RATE ) As NET_APPL_AMT,

			Sum( K0.WRITEOFF_AMOUNT * K7.EXCHANGE_RATE ) As WRTOFF_AMT,

			Sum( K0.GROSS_APPLIED_AMOUNT ) As GRSS_APPL_A_1,

			Sum( K0.NET_APPLIED_AMOUNT ) As NET_APPL_A_1,

			Sum( K0.WRITEOFF_AMOUNT ) As WRTOFF_A_1,

			Sum( K0.NET_APPLIED_AMOUNT_SETT ) As NET_APPLD_AMT_SETT

From

			EDW_PREPROD.dbo.TDS_RI_CASH AS K0
			JOIN edw_preprod.dbo.map_contract mce ON K0.CONTRACT = mce.be_id
			AND mce.END_DATE = '9999-12-31 00:00:00.000'
			JOIN EDW_PREPROD.dbo.MAP_TIME AS K1

			ON K0.TIRS_CASH_RECON_CREATE_DA = K1.BE_ID

			JOIN EDW_PREPROD.dbo.ATT_CURRENCY_STORED AS K2

			ON K0.GROSS_APPLIED_AMOUNT_UOM = K2.BE_ID

			JOIN EDW_PREPROD.dbo.ATT_CURRENCY_STORED AS K3

			ON K0.NET_APPLIED_AMOUNT_UOM = K3.BE_ID

			JOIN EDW_PREPROD.dbo.ATT_CURRENCY_STORED AS K4

			ON K0.WRITEOFF_AMOUNT_UOM = K4.BE_ID

			JOIN EDW_PREPROD.dbo.TDS_TIRS_EXCH_RT AS K5

			ON K1.MONTH_ = K5.MONTH

			JOIN EDW_PREPROD.dbo.TDS_TIRS_EXCH_RT AS K6

			ON K1.MONTH_ = K6.MONTH

			JOIN EDW_PREPROD.dbo.TDS_TIRS_EXCH_RT AS K7

			ON K1.MONTH_ = K7.MONTH

Where

			K0.AD_ID = '13671111'
AND         mce.PLCY_SRC = 'TIRS'

And			K1.START_DATE <= K0.TRANSACTION_DATE

And			K1.END_DATE > K0.TRANSACTION_DATE

And			K2.START_DATE <= GETDATE()

And			K2.END_DATE > GETDATE()

And			K3.START_DATE <= GETDATE()

And			K3.END_DATE > GETDATE()

And			K4.START_DATE <= GETDATE()

And			K4.END_DATE > GETDATE()

And			K5.AD_ID = '6207923'

And			K5.EXCHANGE_RATE_TYPE = '6207976'

And			K0.GROSS_APPLIED_AMOUNT_UOM = K5.STORED_CURRENCY__STORED_

And			K5.DISPLAY_CURRENCY__DISPLAY = 'K99554'

And			K6.AD_ID = '6207923'

And			K6.EXCHANGE_RATE_TYPE = '6207976'

And			K0.NET_APPLIED_AMOUNT_UOM = K6.STORED_CURRENCY__STORED_

And			K6.DISPLAY_CURRENCY__DISPLAY = 'K99554'

And			K7.AD_ID = '6207923'

And			K7.EXCHANGE_RATE_TYPE = '6207976'

And			K0.WRITEOFF_AMOUNT_UOM = K7.STORED_CURRENCY__STORED_

And			K7.DISPLAY_CURRENCY__DISPLAY = 'K99554'

Group By

			K0.CASH_RECONCILIATION,

			K0.CONTRACT,

			K0.TIRS_CASH_PERIOD_CLOSED_D,

			K0.TIRS_CASH_PERIOD_OF_BOOKE,

			K0.TIRS_CASH_RECON_CREATE_DA,

			K0.TIRS_CASH_RECON_LAST_REVI,

			K0.TIRS_ORIG_TIRS_ORIGINAL_C,

			K0.TIRS_SETT_TIRS_ORIGINAL_C1,

			K0.TRANSACTION_DATE,

			K0.TRANSACTION_REF,

			K0.CashRecvdCode,

			K0.SettExchngRate,

			K2.BE_NAME,

			K3.BE_NAME,

			K4.BE_NAME
) K0

Group By

			K0.RECON_OID,

			K0.CONTRACT_OID,

			K0.TIRS_CASH_PRD_CLSD_DAY__O,

			K0.TIRS_CASH_PRD_BOOK_ITEM_D,

			K0.TIRS_CASH_RECON_CRTD_DT_D,

			K0.TIRS_CASH_RECON_REV_DT_DA,

			K0.TIRS_ORIG_TIRS_ORIG_CURR_,

			K0.TIRS_SETT_TIRS_ORIG_CURR_,

			K0.TRANSACTION_DATE,

			K0.TRANSACTION_REFERENCE,

			K0.CashRecvdCode,

			K0.SettExchngRate,

			K0.GRSS_APPL_AMT_UNITS,

			K0.NET_APPL_AMT_UNITS,

			K0.WRTOFF_AMT_UNITS
			
			OPTION  ( MAXDOP 8 )
        ;
  
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG()  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
	    
        SET @vn_max_external_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	    
        SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_external_event_id)
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id    

        COMMIT TRANSACTION  
        
		ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
		
	
                
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION ;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY() ;  
        SET @vn_error_state = ERROR_STATE() ;  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .'  
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id  
  
  		  ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE() ;  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH

