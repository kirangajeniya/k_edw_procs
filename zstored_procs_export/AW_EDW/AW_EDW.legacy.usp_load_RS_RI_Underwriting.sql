-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_RI_Underwriting


/*
SELECT COUNT(*)
FROM edw_preprod.WHSUSR.RS_RI_Underwriting tds
JOIN edw_preprod.dbo.map_contract mce
ON tds.CNTRCT_SEC_OID = mce.be_id
--WHERE mce.PLCY_SRC = 'OPENBOX'  -- 12,770
WHERE mce.PLCY_SRC = 'TIRS'  -- 337,536
*/
--exec [AW_EDW].[legacy].[usp_load_RS_RI_Underwriting]

CREATE PROCEDURE [legacy].usp_load_RS_RI_Underwriting
AS 

----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 07 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_RI_Underwriting
-- TAP 03/07/2013 - Change to truncate table and insert into for RS_RI_Underwriting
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
    SET @vs_process_name = 'legacy.usp_load_RS_RI_Underwriting'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

    ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_RI_Underwriting DISABLE
	
    BEGIN TRY  

        BEGIN TRANSACTION  
  
        --TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_RI_Underwriting
		DELETE tds
        FROM EDW_PREPROD.WHSUSR.RS_RI_Underwriting tds
        JOIN edw_preprod.dbo.map_contract mce
        ON tds.CNTRCT_SEC_OID = mce.be_id
        WHERE mce.PLCY_SRC = 'TIRS'  -- 10,214,928
		AND mce.END_DATE = '9999-12-31 00:00:00.000'

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_RI_Underwriting
                ( CNTRCT_SEC_OID ,
                  TIRS_ADJ_DT_FROM_DAY_OID ,
                  TIRS_ADJ_DT_TO_DAY_OID ,
                  TIRS_ORIG_TIRS_ORIG_CURR_ ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  AWAC_EST_PREM ,
                  BRKRG_FEE ,
                  DPST_PREM ,
                  INIT_EST_PREM ,
                  EST_PREM ,
                  FLAT_MIN_PREM ,
                  SUBJ_PREM ,
                  AWAC_EST_PREM_USD ,
                  BRKRG_FEE_USD ,
                  DPST_PREM_USD ,
                  EST_PREM_USD ,
                  FLAT_MIN_PREM_USD ,
                  INIT_EST_PREM_USD ,
                  SUBJ_PREM_USD
			    )
                SELECT  K0.CNTRCT_SEC_OID AS CNTRCT_SEC_OID ,
                        K0.TIRS_ADJ_DT_FROM_DAY_OID AS TIRS_ADJ_DT_FROM_DAY_OID ,
                        K0.TIRS_ADJ_DT_TO_DAY_OID AS TIRS_ADJ_DT_TO_DAY_OID ,
                        K0.TIRS_ORIG_TIRS_ORIG_CURR_ AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        SUM(K0.AWAC_EST_PREM) AS AWAC_EST_PREM ,
                        SUM(K0.BRKRG_FEE) AS BRKRG_FEE ,
                        SUM(K0.DPST_PREM) AS DPST_PREM ,
                        SUM(K0.INIT_EST_PREM) AS INIT_EST_PREM ,
                        SUM(K0.EST_PREM) AS EST_PREM ,
                        SUM(K0.FLAT_MIN_PREM) AS FLAT_MIN_PREM ,
                        SUM(K0.SUBJ_PREM) AS SUBJ_PREM ,
                        SUM(K0.AWAC_EST_PREM_USD) AS AWAC_EST_PREM_USD ,
                        SUM(K0.BRKRG_FEE_USD) AS BRKRG_FEE_USD ,
                        SUM(K0.DPST_PREM_USD) AS DPST_PREM_USD ,
                        SUM(K0.EST_PREM_USD) AS EST_PREM_USD ,
                        SUM(K0.FLAT_MIN_PREM_USD) AS FLAT_MIN_PREM_USD ,
                        SUM(K0.INIT_EST_PREM_USD) AS INIT_EST_PREM_USD ,
                        SUM(K0.SUBJ_PREM_USD) AS SUBJ_PREM_USD
                FROM    ( SELECT    K0.CONTRACT_SECTION AS CNTRCT_SEC_OID ,
                                    K0.TIRS_UNDERWRITING_PREMIUM AS TIRS_ADJ_DT_FROM_DAY_OID ,
                                    K0.TIRS_UNDERWRITING_PREMIUM1 AS TIRS_ADJ_DT_TO_DAY_OID ,
                                    K0.TIRS_ORIG_TIRS_ORIGINAL_C AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    SUM(K0.AWAC_ESTIMATED_PREMIUM) AS AWAC_EST_PREM ,
                                    SUM(K0.BROKERAGE_FEE) AS BRKRG_FEE ,
                                    SUM(K0.DEPOSIT_PREMIUM) AS DPST_PREM ,
                                    SUM(K0.INITIAL_ESTIM_PREMIUM) AS INIT_EST_PREM ,
                                    SUM(K0.ESTIMATED_PREMIUM) AS EST_PREM ,
                                    SUM(K0.FLAT_MINIMUM_PREMIUM) AS FLAT_MIN_PREM ,
                                    SUM(K0.SUBJECT_PREMIUM) AS SUBJ_PREM ,
                                    SUM(K0.AWAC_ESTIMATED_PREMIUM__U) AS AWAC_EST_PREM_USD ,
                                    SUM(K0.BROKERAGE_FEE__USD_) AS BRKRG_FEE_USD ,
                                    SUM(K0.DEPOSIT_PREMIUM_USD_) AS DPST_PREM_USD ,
                                    SUM(K0.ESTIMATED_PREMIUM_USD_) AS EST_PREM_USD ,
                                    SUM(K0.FLAT_MINIMUM_PREMIUM__USD) AS FLAT_MIN_PREM_USD ,
                                    SUM(K0.INITIAL_ESTIM_PREMIUM__US) AS INIT_EST_PREM_USD ,
                                    SUM(K0.SUBJECT_PREMIUM_USD_) AS SUBJ_PREM_USD
                          FROM      EDW_PREPROD.dbo.TDS_RI_UNDERWRITING AS K0
						  JOIN edw_preprod.dbo.map_contract mce ON K0.CONTRACT_SECTION = mce.be_id
						  AND mce.END_DATE = '9999-12-31 00:00:00.000'
                          WHERE     K0.AD_ID = '13845560'
						  AND       mce.PLCY_SRC = 'TIRS'
                          GROUP BY  K0.CONTRACT_SECTION ,
                                    K0.TIRS_UNDERWRITING_PREMIUM ,
                                    K0.TIRS_UNDERWRITING_PREMIUM1 ,
                                    K0.TIRS_ORIG_TIRS_ORIGINAL_C ,
                                    K0.TRANSACTION_DATE ,
                                    K0.TRANSACTION_REF
                        ) K0
                GROUP BY K0.CNTRCT_SEC_OID ,
                        K0.TIRS_ADJ_DT_FROM_DAY_OID ,
                        K0.TIRS_ADJ_DT_TO_DAY_OID ,
                        K0.TIRS_ORIG_TIRS_ORIG_CURR_ ,
                        K0.TRANSACTION_DATE ,
                        K0.TRANSACTION_REFERENCE
        OPTION  ( MAXDOP 8 );
  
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
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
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
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
		  
        ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
		
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH

