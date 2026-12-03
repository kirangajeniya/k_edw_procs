-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_MinimuPremium_Expired


CREATE PROC [AT].[usp_getat_MinimuPremium_Expired]  @SrcSystem VARCHAR(25)
 AS
	SET NOCOUNT ON
	SET XACT_ABORT ON

--declare @SrcSystem VARCHAR(25)

select @SrcSystem =   'MINCEDE' -- 'GENIUS'--  'MINCEDPREM'

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@Period datetime =    at.get_accounting_period(), -- '10/01/2021' ,--
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	 
	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION
	 
 
 INSERT INTO at.SubLedger_Details
              ( AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                Amount ,
                DebitCredit ,
                ConversionCode ,
                ConversionRate ,
                OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                Description ,
                LegalEntity ,
                L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                --DueDate ,
                DateAdded ,
               -- CATA_LOB ,
                SourceSystem ,
                Policy_Number ,
               -- PaymentMethod ,
                ICPPercentage ,
                CommissionICPPercent ,
                FETICPPercent ,
                ReportingAmount_3 ,
                ReportingAmount_4 ,
                GeneralDesc ,			   
                AUDIT_NBR ,
                AT_RECON_ID ,
                GD9,GD8,GD7
              )

      
	   SELECT  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                
                 SUM(sub.amount)
                  AS Amount , CASE
           WHEN SUM(sub.Amount) > 0 THEN
               'D'
           WHEN SUM(sub.Amount) = 0 THEN
               CASE
                   WHEN SUM(sub.OtherAmount) > 0 THEN
                       'D'
                   WHEN SUM(sub.OtherAmount) = 0 THEN
                       CASE
                           WHEN SUM(ReportingAmount_3) > 0 THEN
                               'D'
                           WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                               CASE
                                   WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                       'D'
                                   ELSE
                                       'C'
                               END
                           ELSE
                               'C'
                       END
                   ELSE
                       'C'
               END
           ELSE
               'C'
       END AS DebitCredit ,  ConversionCode AS ConversionCode ,
                NULL AS ConversionRate ,
                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,
                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,sub.GD8,sub.GD7
        FROM    (
SELECT AM.AccountingTreatmentID,
       CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))  AS Period,
       AM.AccountCode,
       CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,
       ((RDU.transaction_amount__USD_) * AM.Multiplier) AS Amount,
       CASE WHEN RDU.transaction_amount__USD_ > 0 THEN AM.ContraCreditDebit ELSE AM.CreditDebit END AS DebitCredit,
       AM.ContraCreditDebit,
		   NULL AS ConversionRate,
       Convert(Varchar(5),UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode,
       ((RDU.TRANSACTION_AMOUNT * AM.Multiplier)) AS OtherAmount,
        CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,    
	AM.JournalSource,
	AM.TransactionReference,
	AM.[Description],        
	Convert(Varchar(10),UPPER(RDU.MBU)) AS LegalEntity,
		    ISNULL(L01,'') AS L01,
		    ISNULL(L02,'') AS L02,
		    ISNULL(L03,'') AS L03,
		    ISNULL(L04,'') AS L04,
		    ISNULL(L05,'') AS L05,
		    ISNULL(L06,'') AS L06,
		    ISNULL(L07,'') AS L07,
		    ISNULL(L08,'') AS L08,
		    ISNULL(L09,'') AS L09,
		    ISNULL(L10,'') AS L10,
				0 AS SubjectToPooling,
				0 AS SubjectToICP,
				0 AS SubjectToICPAssumption,
				GETDATE() AS DateAdded,
	   AM.PolicySource AS SourceSystem,
				MPD.PLCY_NBR,
				TRANSACTIONICP,
			  icp.commissionicp,
		    icp.Feticp,          
        ((RDU.TRANSACTION_AMOUNT * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3,
        ((RDU.TRANSACTION_AMOUNT * AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4,
--        GD1 
		@SrcSystem  AS GeneralDesc,
		    RDU.AUDIT_NBR AS AUDIT_NBR,
        NULL AS GD7,
		    GD8 AS GD8,
      	NULL AS GD9
From EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU
INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
ON MPD.BE_ID = RDU.DIRECT_MSTR_PLCY_OID
LEFT OUTER JOIN EDW_PREPROD.DBO.ATT_TRANSACTION_INSURER ATI
ON ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
LEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR
ON ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
LEFT OUTER JOIN EDW_PREPROD.DBO.LOOKUP_COMMISSION_ICP ICP
ON ICP.INSURERCODE =  ATI.TRANSACTION_INSURER_CODE  COLLATE LATIN1_GENERAL_CI_AI
AND UPPER(ICP.BUSINESSTYPE) = UPPER(MPD.ASSMD_DIRECT_NAME) COLLATE LATIN1_GENERAL_CI_AI
AND MPD.INCEPT__1 BETWEEN ICP.STARTDATE AND ICP.ENDDATE	
Left Outer Join [EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] RC
ON RDU.REV_CD_OID=RC.BE_ID

--INNER JOIN EDW_PREPROD.DBO.MAP_REVENUE_CODE RC
--        ON RC.BE_ID = RDU.REV_CD_OID
 INNER JOIN at.UTF_Get_AT_Meta(900585, 'MINCEDE') AM
    ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
WHERE RDU.TRANSACTION_AMOUNT <> 0
--	AND GD1 = @SrcSystem
--and 	mpd.policy_source = @SrcSystem
          and ATI.END_DATE='12/31/9999'
AND [AUDIT_NBR] like 'PR-MINPRM%'
--and accounting_period_date ='2021-10-01 00:00:00.000'
and RC.REV_CD_CD =   'PCMINNETPRMEXP'
and TRANS_REF1 collate Latin1_General_CI_AI not in ( select Transref1 from [AT].[Control_MinimumCededTreaties_Expired])

And RDU.accounting_period_date = @Period
   ) AS sub 
        GROUP BY AccountingTreatmentID ,
                Period ,
                AccountCode,
                TransactionReference ,
                TransactionDate ,
                DebitCredit , 
                ConversionCode ,
                ConversionRate ,
                JournalType ,
                JournalSource ,
                [DESCRIPTION] ,
                LegalEntity ,
                SubjectToPooling ,
                SubjectToICP ,
                SourceSystem ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GeneralDesc ,
                sub.GD9 ,
                sub.AUDIT_NBR ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                
                sub.ContraCreditDebit ,
                SubjectToICPAssumption,
				 sub.dateadded, sub.GD8,sub.GD7  HAVING  SUM(sub.Amount) <> 0;

INSERT INTO [AT].[Control_MinimumCededTreaties_Expired]

select -- 25245
distinct 	[accounting_period_date] ,
	TRANS_REF1 as Transref1 ,
	REV.REV_CD_CD

/*

RI.INCEPT__1,
RDU.source_key,TRANS_REF1, part.PART_CD , part.be_name
, ATI.TRANSACTION_INSURER_CODE
,ATL.TRANSACTION_LINE_OF_BUSIN
,ORGCUR.ORIG_CURR_CD
,ATB.TXN_BRCH_CD,
accounting_period_date
,MPD.PLCY_NBR
,[TXN_PROD_DEPT_CD]
,[TXN_PROD_DEPT_NM]
,RI.ASSRD_CD
,FINANCIALS_EXCHANGE_RATE
,TRANSACTION_Amount, [TRANSACTION_AMOUNT__USD_]
,REV.REV_CD_CD
,REV.be_name
,RDU."L01" ,
RDU."L02" ,
RDU."L03" ,
RDU."L06" ,
RDU."L10" ,
RDU."L04" ,
RDU."L07" ,
MBU, GD1, RDU.source_key--,--RDU.AUDIT_NBR
,mpd.policy_source 
*/
from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI on RDU.CEDED_MSTR_PLCY_OID = RI.BE_ID

lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
on ATB.BE_ID = RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
Left Outer Join [EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
ON RDU.REV_CD_OID=REV.BE_ID
LEFT outer join EDW_PREPROD.dbo.ATT_PART_EDW part on part.BE_ID = RDU.PART_OID and part.END_DATE = '12/31/9999'

Where [AUDIT_NBR] like 'PR-MINPRM%'
and accounting_period_date =  @period -- '2021-11-01 00:00:00.000' -- @Period
and REV.REV_CD_CD =   'PCMINNETPRMEXP'
--  and mpd.policy_source = 'GENIUS'
-- and RDU.MBU = 'ASC'
and RDU.TRANSACTION_AMOUNT <> 0
  --TRANS_REF1


  	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=@SrcSystem

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=@SrcSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

