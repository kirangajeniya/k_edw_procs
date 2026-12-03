-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_Dragon_PremiumTax


CREATE PROCEDURE dbo.usp_update_Dragon_PremiumTax
AS
	/*****************************************************************************
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		?			?				?
	**		2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
	******************************************************************************/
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
BEGIN 
		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_for_load AS DATE))

		 --- update  tax for US 

		 UPDATE  TDS SET tds.PREMIUM_TAX_USD = isnull(isnull(sctr.TaxRate,sctr1.TaxRate),0) *  ISNULL(tds.PREMIUMUSD,0) , tds.PREMIUM_TAX = isnull(isnull(sctr.TaxRate,sctr1.TaxRate),0) *  ISNULL(tds.PREMIUM,0) 
  FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS INNER JOIN
                                EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON TDS.TRANSACTION_ASSURED_OID=ASSRD.BE_ID AND ASSRD.END_DATE='12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB_EDW ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB_EDW.BE_ID AND MAP_TRANSACTION_ASLOB_EDW.END_DATE = '12/31/9999' INNER JOIN   
                                EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN								
                                EDW_PREPROD.DBO.MAP_REVENUE_CODE RC ON RC.BE_ID = tds.REV_CD_OID INNER JOIN
                                EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE='12/31/9999' AND ATT_PLCY.POLICY_SOURCE='DRAGON'
								Left outer join Accounting.admin.StateCarrierTaxRate sctr on -- Get State Tax Rate
       sctr.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
       sctr.EDWLegalEntityCode =TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
       sctr.ASLOB = MAP_TRANSACTION_ASLOB_EDW.TRANSACTION_ASLOB_CODE COLLATE database_default and
       sctr.EntryDate = (select max(z.EntryDate) from Accounting.admin.StateCarrierTaxRate z
                         where z.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
                               z.ASLOB = MAP_TRANSACTION_ASLOB_EDW.TRANSACTION_ASLOB_CODE COLLATE database_default and
                               z.EDWLegalEntityCode = TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
                               z.EntryDate<=tds.accounting_period_date)
								Left outer join Accounting.admin.StateCarrierTaxRate sctr1 on -- Get State Tax Rate
       sctr1.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
       sctr1.EDWLegalEntityCode =TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
       sctr1.ASLOB = 'ALL' COLLATE database_default and
       sctr1.EntryDate = (select max(z.EntryDate) from Accounting.admin.StateCarrierTaxRate z
                         where z.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
                               z.ASLOB = 'ALL' COLLATE database_default and
                               z.EDWLegalEntityCode = TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
                               z.EntryDate<=tds.accounting_period_date)
	WHERE MAP_POLICY.policy_source ='dragon'   AND TDS.source_key =3 AND  MAP_POLICY.RISK_LOC_CTRY_CD='USA'
	AND RC.REV_CD_CD ='PRM' and TDS.MBU IN  ('USC','UDN') and TDS.[L01] <> 'DNC'
    and (TRX_INSURER.TRANSACTION_INSURER_CODE = 'GAIC' or (TRX_INSURER.TRANSACTION_INSURER_CODE <> 'GAIC' and MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'))
    AND TDS.accounting_period_date = @accounting_period_for_load
	AND (TDS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(TDS.accounting_period_date, TDS.insert_datetime, @builds_count) = 1 )
  
		 --- update  tax for Canda 
								UPDATE  TDS SET tds.PREMIUM_TAX_USD = isnull(sctr.TaxRate,isnull(sctr2.TaxRate,0)) *  ISNULL(tds.PREMIUMUSD,0) , tds.PREMIUM_TAX = isnull(sctr.TaxRate,isnull(sctr2.TaxRate,0)) *  ISNULL(tds.PREMIUM,0) 
  FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS INNER JOIN
                                EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON TDS.TRANSACTION_ASSURED_OID=ASSRD.BE_ID AND ASSRD.END_DATE='12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' INNER JOIN
                                  EDW_PREPROD.DBO.MAP_REVENUE_CODE RC
                                  ON RC.BE_ID = tds.REV_CD_OID INNER JOIN

					            EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MP_TASLOB ON TDS.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID AND MP_TASLOB.END_DATE = '12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' INNER JOIN
                                EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN								
                                EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE='12/31/9999' AND ATT_PLCY.POLICY_SOURCE='DRAGON'
								Left outer join Accounting.admin.CanadaProvinceTaxRate sctr on -- Get State Tax Rate
       sctr.ProvinceCode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
       sctr.aslob = MP_TASLOB.TRANSACTION_ASLOB_NAME collate database_default and
       sctr.EntryDate = (select max(z.EntryDate) from Accounting.admin.CanadaProvinceTaxRate z
                         where z.ProvinceCode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
                               Z.aslob = MP_TASLOB.TRANSACTION_ASLOB_NAME collate database_default and

                               z.EntryDate<=tds.accounting_period_date)
							   	Left outer join Accounting.admin.CanadaProvinceTaxRate sctr2 on -- Get State Tax Rate
       sctr2.ProvinceCode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
       sctr2.aslob ='ALL' and
       sctr2.EntryDate = (select max(z.EntryDate) from Accounting.admin.CanadaProvinceTaxRate z
                         where z.ProvinceCode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
                               Z.aslob = 'ALL' and

                               z.EntryDate<=tds.accounting_period_date)
								WHERE MAP_POLICY.policy_source ='Dragon'   AND TDS.source_key =3 AND  MAP_POLICY.RISK_LOC_CTRY_CD='Canad'
								AND RC.REV_CD_CD ='PRM'  
								and TRX_INSURER.TRANSACTION_INSURER_CODE in ('DNA')
  and (TRX_INSURER.TRANSACTION_INSURER_CODE = 'GAIC' or (TRX_INSURER.TRANSACTION_INSURER_CODE <> 'GAIC' and MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'))
	AND TDS.accounting_period_date = @accounting_period_for_load
	AND (TDS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(TDS.accounting_period_date, TDS.insert_datetime, @builds_count) = 1 )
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

            SET @v_user_message = 'Error: dbo.usp_update_Dragon_PremiumTax  between '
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
	
