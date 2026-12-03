-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_ProfitSharing_Quarterly_V6



CREATE  PROCEDURE   [dbo].[usp_Insert_Subledger_ProfitSharing_Quarterly_V6] (@Period VARCHAR(07))

AS 

/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_ProfitSharing_Quarterly]  for a specific period
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the Quater to be loaded
**                 Schedule Quaterly Day 5
** 
**     Tables:  SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS
**
**      Treatments:
**                 'Quarterly Profit Sharing'           AccountingTreatmentid = 76  
**
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     12/01/2010   CJ                        Created Procedure  
**     12/01/2010   CJ                        Subtract last quarter from current Quarter for Amount and Other Amount
**     01-13-2011   CJ                        Updaetd for SourceSystem
**     04-11-2012   VB                        Updated the Source Profit Sharing Table and also 3 columns which have changed too.
												1. Accouting_Period > Accounting_Period
												2. PSAMTLASTQUARTER  > PROFIT_SHARING_AMT_LAST_QTR
												3. PROFITSHARINGAMT  > PROFIT_SHARING_Amount
**
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100)
      , @vn_last_processed_event_id BIGINT
      , @vn_max_event_id BIGINT
      , @vdt_process_start_datetime DATETIME
      , @vdt_process_end_datetime DATETIME
      , @vn_rows_processed BIGINT
      , @vdt_data_datetime DATETIME
      , @vs_user_message VARCHAR(8000)
      , @vn_error INT
      , @vn_error_severity INT
      , @vn_error_state INT
      , @vs_object_name VARCHAR(50)
      , @Accounting_Period DATETIME

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
     
----------------------------------------  Insert Quarterly Profit Sharing -------------------------------------------
----------------  Right now Profit Sharing will only use Legal Entity DNA  -------------------------------------------        

        INSERT  INTO [Accounting].[dbo].[SubLedger_v6]
                ( [AccountingTreatmentID]
                , [Period]
                , [AccountCode]
                , [TransactionDate]
                , [Amount]
                , [DebitCredit]
                , [ConversionCode]
                , [ConversionRate]
                , [OtherAmount]
                , [JournalType]
                , [JournalSource]
                , [TransactionReference]
                , [Description]
                , [LegalEntity]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_10]
				  , [DueDate]
                , [DateAdded]
                , [CATA_LOB]
                , [SourceSystem]
				,GeneralDesc
                , [Policy_Number]   
                )
                SELECT  admn.AccountingTreatmentID
                      , CAST(DATEPART(year , ibnr.Period) AS CHAR(04)) + '0'
                        + REPLICATE('0' ,
                                    2 - LEN(DATEPART(month , ibnr.Period)))
                        + CAST(DATEPART(month , ibnr.Period) AS CHAR(02)) AS AccountingPeriod
                      , admn.AccountCode AS AccountCode
                      , CONVERT(VARCHAR(10) , GETDATE() , 112) AS TransactionDate
                      , ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )
                              * admn.Multiplier , 2) AS Amount
                      , CASE WHEN ROUND(( ibnr.PROFITSHARINGAMT
                                          - ibnr.PSAMTLASTQUARTER ) , 2) > 0
                             THEN CreditDebit
                             ELSE ContraCreditDebit
                        END AS CreditDebit
                      , 'USD' AS CurrencyCode -- This will always be USD for IBNR
                      , CONVERT(DECIMAL(10 , 8) , 1.00) AS ConverstionRate -- This will always be 1 for IBNR
                      , ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )
                              * admn.Multiplier , 2) AS OtherAmount -- Same as above, no need to calculate currency exchange
                      , admn.JournalType
                      , admn.JournalSource
                      , 'IBNR' AS TransactionReference
                      , 'Profit Sharing - Dragon' AS Description
                      , ibnr.LegalEntity AS LegalEntity     
					  , 'USP' AS L01
					  ,  'NAD' AS L02
					  , 'CCS0301' AS L03
					  ,'' AS L04
					  ,'' AS L05					 
					  ,'UNYC' AS L06
					   , case when FINANCIAL_PRODUCT_GRP ='PSYCH'
					  then '208ZZZ' when  FINANCIAL_PRODUCT_GRP ='PSYCHOLMM' then '211ZZZ'
					  else  '999ZZZ' end  as L07
					  ,ASLOB AS L10
                      , NULL AS DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
                      , GETDATE() AS DateAdded
                      , 'C5' AS CATA_LOB
                      , admn.SourceSystem AS SourceSystem
					  , admn.SourceSystem AS GeneralDesc
                      , NULL AS Policy_Number
                FROM    ( SELECT    CONVERT(VARCHAR(10) , Accounting_Period , 112) Period
                                  , Accounting_Period
                                  , 'USC' AS LegalEntity
                                  --, 'DNA' AS SourceLegalEntity
                                  , a.FINANCIAL_PRODUCT_GRP
                                  , CASE WHEN a.FINANCIAL_PRODUCT_GRP IS NULL
                                         THEN '  '
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'MEDPL' , 'PSYCH' , 'LIFESCI' ,
                                              'MMLTC' ) THEN 110
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'MEDIAOCC' , 'PGUOCC' ,
                                              'ALLIEDAPA' , 'GLHARTANC' ,
                                              'CASGLOCCS' , 'CASGLOCCB' ,
                                              'CASPROCCS' , 'CASPROCCB' ,
                                              'CASGLOCCSP' , 'CASGLOCCBP' ,
                                              'CASPROCCSP' , 'CASPROCCBP' )
                                         THEN 171
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'CASDBAB' , 'CASFVWCB' ,
                                              'CASDBAS' , 'CASFVWCS' )
                                         THEN 340
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'FIRES' , 'FIREB' ) THEN 10
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'ALLIEDS' , 'ALLIEDB' ) THEN 20
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'EARTHQS' , 'EARTHQB' ) THEN 120
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'MACHINES' , 'MACHINEB' )
                                         THEN 270
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'INLANDS' , 'INLANDB' ) THEN 90
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (
                                              'APDS' , 'APDB' ) THEN 212
                                         ELSE 172
                                    END AS ASLOB
                                  , CAST(PROFIT_SHARING_Amount AS DECIMAL(19 ,
                                                              2)) AS PROFITSHARINGAMT
                                  , CAST(PROFIT_SHARING_AMT_LAST_QTR AS DECIMAL(19 ,
                                                              2)) AS PSAMTLASTQUARTER
			--from SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS a 
                          FROM      [IBNR].[dbo].[DW_PROFIT_SHARING_CALCS] a
                          WHERE     CAST(DATEPART(year , Accounting_Period) AS CHAR(04))
                                    + '0' + REPLICATE('0' ,
                                                      2 - LEN(DATEPART(month ,
                                                              Accounting_Period)))
                                    + CAST(DATEPART(month , Accounting_Period) AS CHAR(02)) = @Period -- Fact table	
                          
                        ) ibnr
                        JOIN ( SELECT   AT.AccountingTreatmentID
                                      , cnt.AccountCode
                                      , cnt.Multiplier
                                      , cnt.CreditDebit
                                      , cnt.ContraCreditDebit
                                      , 'USD' AS CONVERSIONCODE
                                      , 1.00 AS CONVERSIONRATE
                                      , cus.JournalType
                                      , cus.JournalTypeYE
                                      , cus.JournalSource
                                      , cus.SourceSystem
                                      , cnt.SunGardAccountCode
                                      , cus.TransactionReference
                                      , cus.LegalEntity AS LegalEntity
                                      --, legal.EdwLegalEntityCode AS SourceLegalEntity
                               FROM     admin.AccountingTreatmentCustomizations_v6 cus
                                        --INNER JOIN DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
                                        --ON legal.LegalEntityCode = cus.LegalEntity
                                        INNER JOIN admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
                                        ON cus.AccountingTreatmentID = cnt.AccountingTreatmentID
                                           --AND cnt.LegalEntity = legal.LegalEntityCode
                                        INNER JOIN admin.AccountingTreatment_v6 at -- Accounting Treatment
                                        ON cnt.AccountingTreatmentID = at.AccountingTreatmentID
                               WHERE    at.SubjectArea = 'IBNR'
                                        AND cus.SourceSystem = 'DRAGON'
                                        AND at.Treatment = 'Profit Sharing'
                                        --AND legal.legalentitycode = 'DNA'
                                        --AND cnt.legalentity = 'DNA'
                                        --AND cus.Legalentity = 'DNA'
                             ) admn --  AccountingTreatmentid = 76
                        ON ibnr.Legalentity = admn.LegalEntity
                           --AND ibnr.SourceLegalEntity = admn.SourceLegalEntity   
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id ,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = NULL ,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = @vs_user_message ,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name ,
            @object_name = @vs_object_name , @user_message = @vs_user_message ,
            @status = 0 , @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


	 

