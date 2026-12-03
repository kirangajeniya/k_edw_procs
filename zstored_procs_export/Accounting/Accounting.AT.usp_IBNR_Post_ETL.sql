-- Database: Accounting
-- Schema: AT
-- Procedure: usp_IBNR_Post_ETL




--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	


CREATE      procedure [AT].[usp_IBNR_Post_ETL] 
(
@Period varchar(7) ,
@Frequency int

/*
-----------------------------------------------------------------------------------------------------------------------
SP--  usp_IBNR_PostETL
  --  This i
  --12/09/2021 Update ReportingAmount_3 =0.000 ,ReportingAmount_4 =0.000 for quarterly IBNR
-----------------------------------------------------------------------------------------------------------------------
****************************************************************************************************************************************************
SUMMARY OF CHANGES
Date(yyyy-mm-dd)    Ticket #     Author              Comments
------------------- ---------  ----------		------------------------------------------------------
2021-12-09										Update ReportingAmount_3 =0.000 ,ReportingAmount_4 =0.000 for quarterly IBNR
2024-03-22          SF-101     Kanagavel A      Added logic correct original amount <0 and reporting amount3>0 cases for journal 'IBQGR','PROIQ'
***************************************************************************************************************************************************
*/

)

as 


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
	@v_error_state INT, 
	@qry VARCHAR(MAX), 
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

begin try
		DECLARE @vsPrintMessage varchar(255)


		
/*************************************************************************************************************************************************************************/
												/**Start Code for delete transactions with if Zero Amount,and XPF  **/	
/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM Accounting.at.Subledger  WHERE ISNULL(AMOUNT,0) = 0 AND ConversionCode = 'XPF' and period = @Period)

DELETE FROM Accounting.at.Subledger  WHERE ISNULL(AMOUNT,0) = 0 AND ConversionCode = 'XPF' and period = @Period 

/*************************************************************************************************************************************************************************/
												/**END Code for delete delete transactions with if Zero Amount,and XPF **/	
/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM Accounting.at.Subledger  WHERE  ConversionCode in ('TUR') and period = @Period)
BEGIN
UPDATE  a
SET  
ConversionCode = 'TRY'
FROM Accounting.at.Subledger  a
WHERE  ConversionCode in ('TUR')  and period = @Period 
END
/*************************************************************************************************************************************************************************/
												/**Start - update IRR/FRF  **/	
/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM Accounting.at.Subledger  WHERE  ConversionCode in ('IRR','FRF') and period = @Period)

UPDATE  a
SET OtherAmount = Amount ,
ConversionCode = 'USD'
FROM Accounting.at.Subledger  a
WHERE  ConversionCode in ('IRR','FRF')  and period = @Period 

/*************************************************************************************************************************************************************************/
												/**END - update IRR/FRF  **/	
/*************************************************************************************************************************************************************************/


-- Delete Subledger_Sign for the current period before loading 
		
DELETE s
FROM Accounting.AT.SubLedger_Sign s
    INNER JOIN Accounting.AT.AccountingTreatmentCustomizations a
        ON a.AccountingTreatmentID = s.AccountingTreatmentID
WHERE s.Period = @Period
      AND a.Frequency = @Frequency
	  AND s.SourceSystem = a.SourceSystem


update a  set   SubjectToPooling = 1
from Accounting.at.Subledger_details a

   where period =  @Period
		  and L_01 = 'UDV'

update a  set   SubjectToPooling = 1
from Accounting.at.Subledger a

   where period =  @Period
		  and L_01 = 'UDV'

/*************************************************************************************************************************************************************************/
												/**Start - update TransactionDate  **/	
/*************************************************************************************************************************************************************************/

UPDATE  a
SET TransactionDate = Cast ( Left(PERIOD,4) + Right (PERIOD,2) + '01' as int)  
FROM Accounting.at.Subledger  a
where (Substring(Cast(TransactionDate as varchar(8)),5,2) != Right (PERIOD,2) 
or Substring(Cast(TransactionDate as varchar(8)),1,4) != left (PERIOD,4) )
 and period = @Period 
--and [JOURNALSOURCE] like '%IB%'

/******************************************************************END - update TransactionDate *******************************************************************************************************/

/*************************************************************************************************************************************************************************/
                              /**Start - Remove StateCode in L_10 for USC - ZSTTA & ZSTAT **/   
/*************************************************************************************************************************************************************************/

UPDATE  a
SET a.L_10 = LEFT(a.L_10,3)
FROM Accounting.at.Subledger  a
where a.JournalType IN ( 'ZSTAT','ZSTTA')
AND LegalEntity = 'USC'
and period = @Period 

/******************************************************End - Remove StateCode in L_10 for USC - ZSTTA & ZSTAT*******************************************************************************************************************/

update a
SET JournalType='FEED'
from Accounting.at.Subledger a
where period = @Period and sourcesystem ='TIRS'
and L_02 = 'RFV'
--and accountingtreatmentId = 100401
and AccountCode in ('51001','20401')


update a
SET JournalType='FEED'
from Accounting.at.Subledger_Details a
where period = @Period and sourcesystem ='TIRS'
and L_02 = 'RFV'
--and accountingtreatmentId = 100401
and AccountCode in ('51001','20401')




IF EXISTS (SELECT  * FROM TEMPDB.DBO.SYSOBJECTS O    WHERE O.XTYPE IN ('U')   AND O.ID = OBJECT_ID(N'TEMPDB..#SUBLEDGER_V6_SIGN')
			)
			DROP TABLE #SUBLEDGER_V6_SIGN;

--INSERT INTO Accounting.at.SubLedger_Sign
		SELECT		[SubLedgerID] AS [OrigSubLedgerID]
					,s.[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,s.[JOURNALTYPE]
					,s.[JOURNALSOURCE]
					,s.[TRANSACTIONREFERENCE]
					,s.[DESCRIPTION]
					,s.[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,s.[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9]
					,s.GD8
					,s.AT_RECON_ID
					,a.[Frequency]
	INTO #SUBLEDGER_V6_SIGN
 
	FROM Accounting.at.Subledger s 
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,Frequency,SourceSystem FROM at.AccountingTreatmentCustomizations) a
	ON a.AccountingTreatmentID = s.AccountingTreatmentID
	and a.SourceSystem = s.SourceSystem
	WHERE s.Period= @Period 
	AND a.Frequency = @Frequency

/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM #SUBLEDGER_V6_SIGN  WHERE (ISNULL(AMOUNT,0) = 0 AND ISNULL(OTHERAMOUNT,0) = 0 AND ISNULL(ReportingAmount_3,0) = 0 AND ISNULL(ReportingAmount_4,0) = 0) )
DELETE FROM #SUBLEDGER_V6_SIGN  WHERE (ISNULL(AMOUNT,0) = 0 AND ISNULL(OTHERAMOUNT,0) = 0 AND ISNULL(ReportingAmount_3,0) = 0 AND ISNULL(ReportingAmount_4,0) = 0) 

/*************************************************************************************************************************************************************************/
												/**END Code for delete transactions with if Zero Amount,other amount, rtpCurr1, RptCurr2 **/	
/*************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
												/** Start Code for Zero USD Amount **/	
/*************************************************************************************************************************************************************************/

IF EXISTS (SELECT AccountingTreatmentID FROM #SUBLEDGER_V6_SIGN  WHERE (ISNULL(AMOUNT,0) = 0 AND (ISNULL(OTHERAMOUNT,0) <>0 OR ISNULL(ReportingAmount_3,0) <> 0 OR ISNULL(ReportingAmount_4,0) <> 0)))
 
BEGIN 

-- added to fix sign issue on Zero USD amount
		UPDATE a
			SET a.DebitCredit = b.CreditDebit
			-- a.OtherAmount = a.OtherAmount * -1
			--,a.ReportingAmount_3 = a.ReportingAmount_3 * -1
			--,a.ReportingAmount_4 = a.ReportingAmount_4 * -1
		-- SELECT b.CreditDebit,b.ContraCreditDebit,a.DebitCredit,a.OtherAmount * -1,a.ReportingAmount_3 * -1, a.ReportingAmount_4 * -1
		FROM #SUBLEDGER_V6_SIGN  a
		INNER JOIN at.AccountingTreatmentControl b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
		WHERE (AMOUNT = 0 AND (OTHERAMOUNT <>0 OR ReportingAmount_3 <> 0 OR ReportingAmount_4 <> 0))
		AND  ( a.LegalEntity NOT IN ('ASC','AHC','APC','AUC') AND a.L_02 NOT IN ('GLA','GLD') AND a.JournalSource NOT  IN
(
'IBQGR',
'PROIQ'
)  )
		--AND a.AccountingTreatmentID = 100037
		AND  ( 
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.OtherAmount,0)) = SIGN(b.Multiplier)) OR
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.ReportingAmount_3,0)) = SIGN(b.Multiplier)) OR
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.ReportingAmount_4,0)) = SIGN(b.Multiplier))
			)

		
		UPDATE a
		SET a.Amount = CASE WHEN ISNULL(otheramount,0) = 0 THEN 
						CASE WHEN ISNULL(ReportingAmount_3,0) = 0 THEN SIGN(ReportingAmount_4) * 0.01
							 ELSE SIGN(ReportingAmount_3) * 0.01 END 
					  ELSE SIGN(OtherAmount) * 0.01 END 
		FROM #SUBLEDGER_V6_SIGN  a
		WHERE (ISNULL(AMOUNT,0) = 0 AND (ISNULL(OTHERAMOUNT,0) <>0 OR ISNULL(ReportingAmount_3,0) <> 0 OR ISNULL(ReportingAmount_4,0) <> 0)) 
		AND    ( a.LegalEntity NOT IN ('ASC','AHC','APC','AUC') AND a.L_02 NOT IN ('GLA','GLD') AND a.JournalSource NOT  IN
(
'IBQGR',
'PROIQ'
)  )
		
END 

/*************************************************************************************************************************************************************************/
												/** END Code for Zero USD Amount **/	
/*************************************************************************************************************************************************************************/



			IF EXISTS (SELECT  * FROM TEMPDB.DBO.SYSOBJECTS O    WHERE O.XTYPE IN ('U')   AND O.ID = OBJECT_ID(N'TEMPDB..#TMPSUBLEDGER_V6')
			)
			DROP TABLE #TMPSUBLEDGER_V6;

IF EXISTS (SELECT * FROM #SUBLEDGER_V6_SIGN  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
																(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0))) )
 
BEGIN 


			SELECT *  INTO #TMPSUBLEDGER_V6 FROM (

			SELECT [OrigSubLedgerID]
				,[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE] 
	 			,AMOUNT * -1    AS AMOUNT 
				, case when [DEBITCREDIT] = 'D' 
				 THEN 'C' else 'D' End  as DEBITCREDIT
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	
				,CASE WHEN ISNULL(OTHERAMOUNT,0) = 0 THEN OTHERAMOUNT
						ELSE CASE WHEN SIGN(OTHERAMOUNT) = SIGN(amount) THEN OTHERAMOUNT * -1
							ELSE (OTHERAMOUNT - AMOUNT) END END AS OTHERAMOUNT
				,[JOURNALTYPE]
				,[JOURNALSOURCE]
				,[TRANSACTIONREFERENCE]
				,[DESCRIPTION]
				,[LEGALENTITY]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_08]
				,[L_09]
				,[L_10]
				,[SUBJECTTOPOOLING]
				,[SUBJECTTOICP]
				,[SUBJECTTOICPASSUMPTION]
				,[DUEDATE]
				,[DATEADDED]
				,[CATA_LOB]
				,[SOURCESYSTEM]
				,[POLICY_NUMBER]
				,[PAYMENTMETHOD]
				,[ICPPERCENTAGE]
				,[COMMISSIONICPPERCENT]
				,[FETICPPERCENT]
				,CASE WHEN ISNULL(REPORTINGAMOUNT_3,0) = 0 THEN REPORTINGAMOUNT_3
						ELSE CASE WHEN SIGN(REPORTINGAMOUNT_3) = SIGN(amount) THEN REPORTINGAMOUNT_3 * -1
							ELSE (REPORTINGAMOUNT_3 - AMOUNT) END END AS REPORTINGAMOUNT_3
				
				,CASE WHEN ISNULL(REPORTINGAMOUNT_4,0) = 0 THEN REPORTINGAMOUNT_4
						ELSE CASE WHEN SIGN(REPORTINGAMOUNT_4) = SIGN(amount) THEN REPORTINGAMOUNT_4 * -1
							ELSE (REPORTINGAMOUNT_4 - AMOUNT) END END AS REPORTINGAMOUNT_4
				,[GENERALDESC]
				,[GD9]
				,[Frequency]
				,GD8
				,AT_RECON_ID
			FROM #SUBLEDGER_V6_SIGN  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
																(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0))) --and  PERIOD =@Period 
 
			UNION ALL


			SELECT [OrigSubLedgerID]
				,[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE]	 
				,([AMOUNT] *2 )     AS AMOUNT
				,[DEBITCREDIT]
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	 	  
				,CASE WHEN ISNULL(OTHERAMOUNT,0) = 0 THEN OTHERAMOUNT
						ELSE CASE WHEN SIGN(OTHERAMOUNT) = SIGN(amount) THEN OTHERAMOUNT * 2
							ELSE AMOUNT END END AS OTHERAMOUNT
				,[JOURNALTYPE]
				,[JOURNALSOURCE]
				,[TRANSACTIONREFERENCE]
				,[DESCRIPTION]
				,[LEGALENTITY]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_08]
				,[L_09]
				,[L_10]
				,[SUBJECTTOPOOLING]
				,[SUBJECTTOICP]
				,[SUBJECTTOICPASSUMPTION]
				,[DUEDATE]
				,[DATEADDED]
				,[CATA_LOB]
				,[SOURCESYSTEM]
				,[POLICY_NUMBER]
				,[PAYMENTMETHOD]
				,[ICPPERCENTAGE]
				,[COMMISSIONICPPERCENT]
				,[FETICPPERCENT]

				,CASE WHEN ISNULL(REPORTINGAMOUNT_3,0) = 0 THEN REPORTINGAMOUNT_3
						ELSE CASE WHEN SIGN(REPORTINGAMOUNT_3) = SIGN(amount) THEN REPORTINGAMOUNT_3 * 2
							ELSE AMOUNT END END AS REPORTINGAMOUNT_3
				
				,CASE WHEN ISNULL(REPORTINGAMOUNT_4,0) = 0 THEN REPORTINGAMOUNT_4
						ELSE CASE WHEN SIGN(REPORTINGAMOUNT_4) = SIGN(amount) THEN REPORTINGAMOUNT_4 * 2
							ELSE AMOUNT END END AS REPORTINGAMOUNT_4
				,[GENERALDESC]
				,[GD9]
				,[Frequency]
				,GD8
				,AT_RECON_ID
			FROM #SUBLEDGER_V6_SIGN  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
																(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0))) --and PERIOD =@Period 
			) AS TBL_V6


					
			INSERT INTO #SUBLEDGER_V6_SIGN
					([OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9]
					,[Frequency]
					,GD8
					,AT_RECON_ID)
 
       SELECT		[OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9] 
					,[Frequency]
					,GD8
					,AT_RECON_ID
			FROM #TMPSUBLEDGER_V6

	     	 
	DELETE  FROM #SUBLEDGER_V6_SIGN  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
														(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0)))  --AND PERIOD = @Period 

END


/*************************************************************************************************************************************************************************/
												/** END Code for Sign issue **/	
/*************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
												/**  IBNR ASiapac Sign issue **/	
/*************************************************************************************************************************************************************************/

			IF EXISTS (SELECT  * FROM TEMPDB.DBO.SYSOBJECTS O    WHERE O.XTYPE IN ('U')   AND O.ID = OBJECT_ID(N'TEMPDB..##TMPSUBLEDGER_V6_rpt3'))
			DROP TABLE ##TMPSUBLEDGER_V6_rpt3;

IF EXISTS (SELECT * FROM #SUBLEDGER_V6_SIGN  a  WHERE ((OTHERAMOUNT < 0 and (ReportingAmount_3 >0 or Amount> 0 or ReportingAmount_4 > 0)) or   
														(OTHERAMOUNT > 0 and (ReportingAmount_3< 0 or amount < 0 or ReportingAmount_4 < 0)))
														AND    a.LEGALENTITY IN ('ASC','AHC','APC','AUC') AND a.L_02 IN ('GLA','GLD') AND a.JournalSource   IN
(
'IBQGR',
'PROIQ'
)  )
 
BEGIN 


			SELECT *  INTO ##TMPSUBLEDGER_V6_rpt3 FROM (

			SELECT [OrigSubLedgerID]
				,[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE] 
	 			,amount   AS AMOUNT 
				, case when [DEBITCREDIT] = 'D' 
				 THEN 'C' else 'D' End  as DEBITCREDIT
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	
				,(ISNULL(OTHERAMOUNT,0) * -1) AS OTHERAMOUNT
				
				,[JOURNALTYPE]
				,[JOURNALSOURCE]
				,[TRANSACTIONREFERENCE]
				,[DESCRIPTION]
				,[LEGALENTITY]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_08]
				,[L_09]
				,[L_10]
				,[SUBJECTTOPOOLING]
				,[SUBJECTTOICP]
				,[SUBJECTTOICPASSUMPTION]
				,[DUEDATE]
				,[DATEADDED]
				,[CATA_LOB]
				,[SOURCESYSTEM]
				,[POLICY_NUMBER]
				,[PAYMENTMETHOD]
				,[ICPPERCENTAGE]
				,[COMMISSIONICPPERCENT]
				,[FETICPPERCENT]
				,CASE WHEN ISNULL(REPORTINGAMOUNT_3,0) = 0 THEN REPORTINGAMOUNT_3
						ELSE CASE WHEN SIGN(OTHERAMOUNT) = SIGN(ReportingAmount_3) THEN REPORTINGAMOUNT_3 * -1
							ELSE (REPORTINGAMOUNT_3 - OtherAmount ) END END AS REPORTINGAMOUNT_3
				
				,CASE WHEN ISNULL(REPORTINGAMOUNT_4,0) = 0 THEN REPORTINGAMOUNT_4
						ELSE CASE WHEN SIGN(OtherAmount) = SIGN(ReportingAmount_4) THEN REPORTINGAMOUNT_4 * -1
							ELSE (REPORTINGAMOUNT_4 - OtherAmount ) END END AS REPORTINGAMOUNT_4
				,[GENERALDESC]
				,[GD9]
				,[Frequency]
				,GD8
				,AT_RECON_ID
			FROM #SUBLEDGER_V6_SIGN  WHERE ((  OTHERAMOUNT < 0 and (ReportingAmount_3 >0 or Amount> 0 or ReportingAmount_4 > 0)) or   
														(OTHERAMOUNT > 0 and (ReportingAmount_3 < 0 or amount < 0 or ReportingAmount_4 < 0)) 
														AND   LEGALENTITY  IN ('ASC','AHC','APC','AUC') AND L_02 IN ('GLA','GLD') AND JournalSource  IN
(
'IBQGR',
'PROIQ'
)  )  --and  PERIOD =@Period 
 
			UNION ALL


			SELECT [OrigSubLedgerID]
				,[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE]	 
				,Amount    AS AMOUNT
				,[DEBITCREDIT]
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	
				,(ISNULL(OTHERAMOUNT,0) * 2) AS OTHERAMOUNT
				
				,[JOURNALTYPE]
				,[JOURNALSOURCE]
				,[TRANSACTIONREFERENCE]
				,[DESCRIPTION]
				,[LEGALENTITY]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_08]
				,[L_09]
				,[L_10]
				,[SUBJECTTOPOOLING]
				,[SUBJECTTOICP]
				,[SUBJECTTOICPASSUMPTION]
				,[DUEDATE]
				,[DATEADDED]
				,[CATA_LOB]
				,[SOURCESYSTEM]
				,[POLICY_NUMBER]
				,[PAYMENTMETHOD]
				,[ICPPERCENTAGE]
				,[COMMISSIONICPPERCENT]
				,[FETICPPERCENT]
				,CASE WHEN ISNULL(REPORTINGAMOUNT_3,0) = 0 THEN REPORTINGAMOUNT_3
						ELSE CASE WHEN SIGN(OTHERAMOUNT) = SIGN(REPORTINGAMOUNT_3) THEN REPORTINGAMOUNT_3 * 2
							ELSE OTHERAMOUNT END END AS ReportingAmount_3
				,CASE WHEN ISNULL(REPORTINGAMOUNT_4,0) = 0 THEN REPORTINGAMOUNT_4
						ELSE CASE WHEN SIGN(OTHERAMOUNT) = SIGN(REPORTINGAMOUNT_4) THEN REPORTINGAMOUNT_4 * 2
							ELSE OTHERAMOUNT END END AS ReportingAmount_4
				,[GENERALDESC]
				,[GD9]
				,[Frequency]
				,GD8
				,AT_RECON_ID
			FROM #SUBLEDGER_V6_SIGN  WHERE (((ISNULL(OTHERAMOUNT,0) * 2)  < 0 and (REPORTINGAMOUNT_3 >0 or Amount> 0 or ReportingAmount_4 > 0)) or   
														(OTHERAMOUnT > 0 and (REPORTINGAMOUNT_3 < 0 or amount < 0 or ReportingAmount_4 < 0)) 
														AND   LegalEntity  IN ('ASC','AHC','APC','AUC') AND L_02 IN ('GLA','GLD') AND JournalSource  IN
(
'IBQGR',
'PROIQ'
)  )  --and PERIOD =@Period 
			) AS TBL_V6


					
			INSERT INTO #SUBLEDGER_V6_SIGN
					([OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9]
					,[Frequency]
					,GD8
					,AT_RECON_ID)
 
       SELECT		[OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9] 
					,[Frequency]
					,GD8
					,AT_RECON_ID
			FROM ##TMPSUBLEDGER_V6_rpt3

	     	 
	DELETE  FROM #SUBLEDGER_V6_SIGN  WHERE ((ReportingAmount_3  < 0 AND (OTHERAMOUNT >0 OR Amount> 0 OR ReportingAmount_4 > 0)) OR   
														(ReportingAmount_3 > 0 AND (OTHERAMOUNT < 0 OR amount < 0 OR ReportingAmount_4 < 0)) 
														AND     LegalEntity  IN ('ASC','AHC','APC','AUC') AND L_02 IN ('GLA','GLD') AND JournalSource  IN
(
'IBQGR',
'PROIQ'
)  ) 
														--AND PERIOD = @Period 

END


/*************************************************************************************************************************************************************************/
												/** END  IBNR ASiapac Sign issue **/	
/*************************************************************************************************************************************************************************/

/*************************************************************************************************************************************************************************/
												/** Final Insert into  SUBLEDGER_V6_SIGN **/	
/*************************************************************************************************************************************************************************/

	INSERT INTO Accounting.at.[SUBLEDGER_SIGN]
					([OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9]
					,[Frequency]
					,GD8
					,AT_RECON_ID
					)
 
       SELECT		[OrigSubLedgerID]
					,[ACCOUNTINGTREATMENTID]
					,[PERIOD]
					,[ACCOUNTCODE]
					,[TRANSACTIONDATE]
					,[AMOUNT]
					,[DEBITCREDIT]
					,[CONVERSIONCODE]
					,[CONVERSIONRATE]
					,[OTHERAMOUNT]
					,[JOURNALTYPE]
					,[JOURNALSOURCE]
					,[TRANSACTIONREFERENCE]
					,[DESCRIPTION]
					,[LEGALENTITY]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SUBJECTTOPOOLING]
					,[SUBJECTTOICP]
					,[SUBJECTTOICPASSUMPTION]
					,[DUEDATE]
					,[DATEADDED]
					,[CATA_LOB]
					,[SOURCESYSTEM]
					,[POLICY_NUMBER]
					,[PAYMENTMETHOD]
					,[ICPPERCENTAGE]
					,[COMMISSIONICPPERCENT]
					,[FETICPPERCENT]
					,[REPORTINGAMOUNT_3]
					,[REPORTINGAMOUNT_4]
					,[GENERALDESC]
					,[GD9] 
					,[Frequency]
					,GD8
					,AT_RECON_ID
		FROM  #SUBLEDGER_V6_SIGN       




		/***************************************************************************************************************************************/

	/***************************************************************************************************************************************/

--when usd amount 0 and reporting amount >0 and original amount <0 	
IF EXISTS ( SELECT 1
			FROM Accounting.at.SubLedger_sign   A
			WHERE ISNULL(A.Amount,0) = 0 
			AND ISNULL(A.OtherAmount,0) <> 0
			AND ISNULL(A.ReportingAmount_3,0) > 0 AND ISNULL(A.OtherAmount,0) < 0 
			AND JournalSource IN ('IBQGR','PROIQ')
			AND Period  = @Period  AND Frequency = @Frequency )
BEGIN 
	
			UPDATE A
			SET ReportingAmount_3 = ReportingAmount_3*-1
			FROM Accounting.at.SubLedger_sign   A
			WHERE ISNULL(A.Amount,0) = 0 
			AND ISNULL(A.OtherAmount,0) <> 0
			AND ISNULL(A.ReportingAmount_3,0) > 0 AND ISNULL(A.OtherAmount,0) < 0 
			AND JournalSource IN ('IBQGR','PROIQ')
			AND Period  = @Period  AND Frequency = @Frequency 

END	
 
 
----- Update IBNR data and Swap the Amounts  for Singapore/HK/AOZ 

UPDATE SUB
SET SUB.ReportingAmount_3 = SUB.Amount,
    SUB.Amount =CASE WHEN SUB.SourceSystem IN ('FIRSTGEN','PREMIUM') THEN  -- 
                         SUB.ReportingAmount_3
						 WHEN SUB.SourceSystem IN ('Genius') AND sub.JournalSource IN ('IBMGR','PROIM','IBMUL','IBQGR','PROIQ')
						 THEN SUB.ReportingAmount_3
                     ELSE
                         CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
                                    * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)
                              ) * SUB.OtherAmount AS DECIMAL(15, 2))
                 END
FROM AT.SubLedger_Sign SUB
    INNER JOIN
    (
        SELECT DISTINCT
            AccountingTreatmentID,
            Frequency
        FROM Accounting.AT.AccountingTreatmentCustomizations
    ) a
        ON a.AccountingTreatmentID = SUB.AccountingTreatmentID
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
        ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
           AND RTOCUSD.JoinMonth = STUFF(SUB.Period, 5, 1, '/')
    INNER JOIN AT.AccountingTreatmentAmount c
        ON c.L01 = SUB.L_01
           AND c.Source = SUB.SourceSystem
           AND c.GD9 IS NULL
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
        ON RT1.ISOCode COLLATE DATABASE_DEFAULT = Amount_currencycode
           AND RT1.JoinMonth = STUFF(SUB.Period, 5, 1, '/')
WHERE (
          JournalSource IN ( 'CATCO', 'IBMAL', 'IBMCE', 'IBMCL', 'IBMGR', 'IBMUL', 'IBQAL', 'IBQCL', 'IBQGR', 'IBQSW',
                             'PCIBM', 'PCIBQ', 'PMIBN', 'PQIBN', 'PROIM', 'PROIQ'   -- We need to confirm our Journal sources 
                           )
      )
      AND SUB.Period = @Period

      AND a.Frequency = @Frequency
   

   
   
   --- update Reporting Amounts to 0 for ICP 
UPDATE SUB
SET SUB.ReportingAmount_3 = 0,
    SUB.ReportingAmount_4 = 0
FROM AT.SubLedger_Sign SUB
    INNER JOIN
    (
        SELECT DISTINCT
            AccountingTreatmentID,
            Frequency
        FROM Accounting.AT.AccountingTreatmentCustomizations
    ) a
        ON a.AccountingTreatmentID = SUB.AccountingTreatmentID
WHERE JournalSource LIKE 'IC%' ---and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
      AND SUB.Period = @Period
       AND a.Frequency = @Frequency
 


 
/*************************************************************************************************************************************************************************/
												/** Start Code for Zero USD Amount **/	
/*************************************************************************************************************************************************************************/

IF EXISTS (SELECT sub.AccountingTreatmentID FROM   Accounting.at.SubLedger_Sign SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
          Frequency
               FROM Accounting.at.AccountingTreatmentCustomizations) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  INNER JOIN at.AccountingTreatmentAmount c
    ON c.L01                                    = SUB.L_01 AND c.Source =sub.SourceSystem
   AND c.GD9 IS NULL
  WHERE    
     SUB.Period  = @Period
   AND a.Frequency = @Frequency AND (ISNULL(sub.AMOUNT,0) = 0 AND (ISNULL(sub.OTHERAMOUNT,0) <>0 OR ISNULL(sub.ReportingAmount_3,0) <> 0 OR ISNULL(sub.ReportingAmount_4,0) <> 0)))
 
BEGIN 

-- added to fix sign issue on Zero USD amount
		UPDATE a
			SET a.DebitCredit = b.CreditDebit
		FROM Accounting.at.SubLedger_Sign   a
		INNER JOIN at.AccountingTreatmentControl b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
		WHERE
		
		   a.Period  = @Period
   AND a.Frequency = @Frequency AND  (AMOUNT = 0 AND (OTHERAMOUNT <>0 OR ReportingAmount_3 <> 0 OR ReportingAmount_4 <> 0))
		--AND a.AccountingTreatmentID = 100037
		AND  ( 
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.OtherAmount,0)) = SIGN(b.Multiplier)) OR
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.ReportingAmount_3,0)) = SIGN(b.Multiplier)) OR
				(a.DebitCredit <> b.CreditDebit AND SIGN(ISNULL(a.ReportingAmount_4,0)) = SIGN(b.Multiplier))
			)

		
		UPDATE a
		SET a.Amount = CASE WHEN ISNULL(otheramount,0) = 0 THEN 
						CASE WHEN ISNULL(ReportingAmount_3,0) = 0 THEN SIGN(ReportingAmount_4) * 0.01
							 ELSE SIGN(ReportingAmount_3) * 0.01 END 
					  ELSE SIGN(OtherAmount) * 0.01 END 
		 FROM Accounting.at.SubLedger_Sign   a
		WHERE
		
		   a.Period  = @Period

   AND a.Frequency = @Frequency
	AND  (ISNULL(AMOUNT,0) = 0 AND (ISNULL(OTHERAMOUNT,0) <>0 OR ISNULL(ReportingAmount_3,0) <> 0 OR ISNULL(ReportingAmount_4,0) <> 0)) 
		
END 

/*************************************************************************************************************************************************************************/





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
	@ps_parameter= 'IBNR'

/*Need to check and see if ICP can be taken care in previous Amount Swap query for ASIA/AUS */

	UPDATE SUB
SET SUB.ReportingAmount_3 = SUB.Amount,
    SUB.Amount = CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
                            * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)
                      ) * SUB.Amount AS DECIMAL(15, 2))
FROM AT.SubLedger_Sign SUB
    INNER JOIN
    (
        SELECT DISTINCT
            AccountingTreatmentID,
            Frequency
        FROM Accounting.AT.AccountingTreatmentCustomizations
    ) a
        ON a.AccountingTreatmentID = SUB.AccountingTreatmentID
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
        ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
           AND RTOCUSD.JoinMonth = STUFF(SUB.Period, 5, 1, '/')
    INNER JOIN AT.AccountingTreatmentAmount c
        ON c.L01 = SUB.L_01
           AND c.Source = SUB.SourceSystem
           AND c.GD9 IS NULL
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
        ON RT1.ISOCode COLLATE DATABASE_DEFAULT = Amount_currencycode
           AND RT1.JoinMonth = STUFF(SUB.Period, 5, 1, '/')
WHERE JournalSource LIKE 'IC%' --- and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
      AND SUB.Period = @Period
      AND a.Frequency = @Frequency


---- Reseting  Reporting amount 0 


		UPDATE Sub SET Sub.ReportingAmount_3 =0.000

		FROM at.SubLedger_Sign Sub WHERE Sub.JournalSource 

		IN
		-- This applies only IBNR Gross monthly Direct and IBNR ceded monthly Direct
		(
		'IBMCE',
		'IBMGR',
		'PROIM'
		) AND  Sub.LegalEntity   IN
		(
		'EUC',
		'LYC',
		'SWC',
		'UDN'
		)

		AND Sub.Period =@Period AND   Sub.Frequency = @Frequency
		AND SourceSystem IN ('DRAGON','TIRS','Openbox')


				UPDATE Sub 
				SET Sub.ReportingAmount_3 =0.000 ,
					Sub.ReportingAmount_4 =0.000
		FROM at.SubLedger_Sign Sub WHERE Sub.JournalSource 

		IN
		(
		'IBQGR',
		'PROIQ'
		) AND  Sub.LegalEntity   IN
		(
 		'LYC'
 		)
		AND AccountCode in ( '20301','20401','14801')
		AND Sub.Period =@Period AND   Sub.Frequency = @Frequency
--		AND SourceSystem IN ('DRAGON','TIRS','Openbox')

		UPDATE Sub 
			SET Sub.ReportingAmount_3 =0.010 ,
			    Sub.ReportingAmount_4 =0.010
		FROM at.SubLedger_Sign Sub WHERE Sub.JournalSource 

		IN
		(
		'IBQGR',
		'PROIQ'
		) AND  Sub.LegalEntity   IN
		(
 		'LYC'
 		)
		AND AccountCode in ('50901','51001','51101'
)
--		 '20301','20401','14801')
		AND Sub.Period =@Period AND   Sub.Frequency = @Frequency
		and Sub.ReportingAmount_3 = 0.00
		and Sub.Amount in (-0.01,0.01)

---- End Reseting  Reporting amount 0 

DECLARE @period1 DATETIME =at.get_accounting_period()
 

 --- delete Zstat for monthly 

IF DATEPART(MONTH,@period1)  NOT  IN (3,6,9,12)
 BEGIN 
 DELETE
 FROM  at.SubLedger_Sign  WHERE JournalType LIKE 'Z%' AND LegalEntity LIKE 'U%'
 AND Period =@period
  

  DELETE FROM  at.SubLedger_Details  WHERE JournalType LIKE 'Z%' AND LegalEntity LIKE 'U%'
 AND Period =@period

 DELETE FROM  at.SubLedger WHERE JournalType LIKE 'Z%' AND LegalEntity LIKE 'U%'
 AND Period =@period

 end

	end try
	begin catch

		set @v_process_end_datetime = current_timestamp
		set @v_error = error_number()
		set @v_error_severity = error_severity() ;
		set @v_error_state = error_state() ;

	set @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ isnull(cast(@v_from as varchar), 'NULL') + ' and '
		+ isnull(cast(@v_to as varchar), 'NULL') + ' .'

	exec etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='IBNR'
		exec etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		set @v_user_message = @v_user_message + error_message() ;
		raiserror ( @v_user_message, @v_error_severity, @v_error_state )

	end catch


