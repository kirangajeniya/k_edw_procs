-- Database: Accounting
-- Schema: AT
-- Procedure: usp_UpdateIBNRData


 
CREATE    PROCEDURE [AT].[usp_UpdateIBNRData] 
(
@Period VARCHAR(7) ,
@SourceSystem VARCHAR(25) = NULL,
@Frequency INT
)

AS 
		  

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

BEGIN TRY
		DECLARE @vsPrintMessage varchar(255)


-- DELETE data FROM SUBLEDGER_V6_SIGN

DELETE s
FROM Accounting.at.Subledger_Sign s 
INNER JOIN Accounting.at.AccountingTreatmentCustomizations a
ON a.AccountingTreatmentID = s.AccountingTreatmentID
WHERE s.Period= @Period 
AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
AND a.Frequency = @Frequency

DELETE FROM 
AT.SUBLEDGER_sign
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900534,900533) -- and ACCOUNTCODE= '14001'-- ,900502,900525,900527)
and SourceSystem = @SourceSystem -- in ('GENIUS','STEADFAST')--  @SourceSystem


UPDATE  at.Subledger SET L_07 =REPLACE(SUBSTRING(ISNULL(L_07,''),1,3)  ,'Z','9')+SUBSTRING(ISNULL(L_07,''),4,3) 
 WHERE L_07 IS NOT NULL  and Period= @Period 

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

/*************************************************************************************************************************************************************************/
												/**END - update TransactionDate **/	
/*************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
                                                                                  /**Start - Remove StateCode in L_10 for USC - ZSTTA & ZSTAT **/   
/*************************************************************************************************************************************************************************/

UPDATE  a
SET a.L_10 = LEFT(a.L_10,3)
FROM Accounting.at.Subledger  a
where a.JournalType IN ( 'ZSTAT','ZSTTA')
AND LegalEntity = 'USC'
and period = @Period 
--and [JOURNALSOURCE] like '%IB%'


UPDATE s
SET s.L_10 = case when AccountCode in ('10701','10703','10704','10705','10706','10707','10708','10709','10710','10717','10718','10719','10720')  
                                         Then 'OIFZZZ'
                           when s.AccountCode in ('10702','10704','10711','10712','10713','10714','10715')  
                                         Then 'SIFZZZ'

                           end

FROM AT.subledger S
 
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,Frequency FROM at.AccountingTreatmentCustomizations) a
	ON a.AccountingTreatmentID = s.AccountingTreatmentID
	WHERE s.Period= @Period 
	AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
	AND a.Frequency = @Frequency 
AND 
s.AccountCode in ('10701','10702','10703','10704','10705','10706','10707','10708','10709','10710',
                            '10711','10712','10713','10714','10715','10716','10717','10718','10719','10720'
                           )
AND s.LegalEntity ='ASC'
AND s.Period = @Period 

--update account code from 23003,14013 to 14001 for asia singapore
UPDATE s
SET s.AccountCode = '14001'
FROM AT.subledger S
where s.AccountCode in ('23003','14013')
and s.AccountingTreatmentID in ('900509','900508')
AND s.LegalEntity ='ASC'
and sourcesystem = IIF(@SourceSystem='genius' ,@SourceSystem,'')
AND s.Period = @Period 

--update account code from 23003,14013 to 14001 for asia Hongkong
UPDATE s
SET s.AccountCode = '14001'
FROM AT.subledger S
where s.AccountCode in ('23003','14013')
and s.AccountingTreatmentID in ('900509','900508')
AND s.LegalEntity  IN ('AHC')
and sourcesystem = IIF(@SourceSystem='genius' ,@SourceSystem,'')
AND s.Period = @Period 

--update account code from 23003,14013 to 14001 for Europe
UPDATE s
SET s.AccountCode = '14001'
FROM AT.subledger S
where s.AccountCode in ('23003','14013')
and s.AccountingTreatmentID in ('900509','900508')
AND s.LegalEntity  IN ('EUC')
and sourcesystem = IIF(@SourceSystem='genius' ,@SourceSystem,'')
AND s.Period = @Period 

                                                                                  /**END - remove StateCode **/ 
/*************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
                                                                                  /**Start - update AUC - 900517- A/c  26341 **/   
/*************************************************************************************************************************************************************************/
UPDATE s 
       SET accountcode ='26431'
FROM at.SubLedger s
WHERE AccountingTreatmentID=900517
       AND period = @Period
       AND LegalEntity = 'AUC'
       AND accountcode ='26404'

	   ----------------------Update FSL to ZSTAT/ZSTTA -----------------------------------

UPDATE A 
SET JOURNALTYPE = 
CASE WHEN JOURNALTYPE = 'FEED' THEN  'ZSTAT'
						WHEN JOURNALTYPE = 'FEEDA' THEN  'ZSTTA'
						ELSE JOURNALTYPE 
END
FROM AT.SUBLEDGER A
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900501,900502,900525,900527)
and SourceSystem = @SourceSystem

UPDATE A 
SET JOURNALTYPE = 
CASE WHEN JOURNALTYPE = 'FEED' THEN  'ZSTAT'
						WHEN JOURNALTYPE = 'FEEDA' THEN  'ZSTTA'
						ELSE JOURNALTYPE 
						END
FROM AT.SUBLEDGER_DETAILS A
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900501,900502,900525,900527)
and SourceSystem = @SourceSystem

---------------End FSL update----------------------------------------------------

/*************************************************************************************************************************************************************************/
                                                              /**END - Update AUC A/c**/ 
/*************************************************************************************************************************************************************************/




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
					,s.GD7
					,s.AT_RECON_ID
					,a.[Frequency]
	INTO #SUBLEDGER_V6_SIGN
 
	FROM Accounting.at.Subledger s 
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,Frequency FROM at.AccountingTreatmentCustomizations) a
	ON a.AccountingTreatmentID = s.AccountingTreatmentID
	WHERE s.Period= @Period 
	AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
	AND a.Frequency = @Frequency


	
		
												/**Start Code for delete transactions with if Zero Amount,other amount, rtpCurr1, RptCurr2 **/	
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
		
END 

/*************************************************************************************************************************************************************************/
												/** END Code for Zero USD Amount **/	
/*************************************************************************************************************************************************************************/

/*************************************************************************************************************************************************************************/
												/** Start  Code for Sign issue **/	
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
				,GD7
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
				,GD7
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
					,GD7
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
					,GD7
					,AT_RECON_ID
			FROM #TMPSUBLEDGER_V6

	     	 
	DELETE  FROM #SUBLEDGER_V6_SIGN  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
														(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0)))  --AND PERIOD = @Period 

END


/*************************************************************************************************************************************************************************/
												/** END Code for Sign issue **/	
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
					,GD7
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
					,GD7
					,AT_RECON_ID
		FROM  #SUBLEDGER_V6_SIGN       




		/***************************************************************************************************************************************/

		/***************************************************************************************************************************************/

		------
   IF @SourceSystem = 'MINCEDE' AND @Frequency = 2
 BEGIN
	 --------------------------------
	  create table #AT_MBU_ReportingCurrency_MC
	  (MBU varchar(3),
	   L_01 varchar(3),
	   ReportingCurrency_3 varchar(3),
	   ReportingCurrency_4 varchar(3)
	  )

	    INSERT INTO #AT_MBU_ReportingCurrency_MC
   VALUES
	( 'AHC', 'AHC', 'HKD', NULL ), 
( 'ASC', 'ASC', 'SGD', NULL ), 
( 'AUC', 'AOZ', 'AUD', NULL ), 
( 'EUC', 'EDU', 'EUR', NULL ), 
( 'EUC', 'ELO', 'EUR', NULL ), 
( 'EUC', 'ESW', 'EUR', NULL ), 
( 'LYC', 'LSL', 'GBP', NULL ), 
( 'LYC', 'LSS', 'GBP', 'SGD'), 
( 'SWC', 'SBB', 'CHF', NULL ), 
( 'SWC', 'SOC', 'CHF', NULL ), 
( 'UDN', 'DNC', 'CAD', NULL )
 
	  UPDATE SUB
	SET Sub.ReportingAmount_3 = CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* Sub.OtherAmount AS DECIMAL(15, 2)) ,
		Sub.ReportingAmount_4 =  CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT2.ExchangeRate, 0)) AS FLOAT)) * Sub.OtherAmount AS DECIMAL(15, 2)) 
	  FROM at.SubLedger_Sign SUB
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
						Frequency
				   FROM Accounting.at.AccountingTreatmentCustomizations) a
		ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
		ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
	   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
	INNER JOIN (SELECT DISTINCT MBU,ReportingCurrency_3 FROM #AT_MBU_ReportingCurrency_MC) c3
		ON c3.MBU                                    = SUB.LegalEntity 
	--   AND c.GD9 IS NULL
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
		ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = c3.ReportingCurrency_3
	   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')

	LEFT JOIN (SELECT DISTINCT MBU,L_01,ReportingCurrency_4 FROM #AT_MBU_ReportingCurrency_MC) c4
		ON c4.MBU                                    = SUB.LegalEntity 
		AND c4.L_01 = SUB.L_01

		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2
		ON RT2.ISOCode COLLATE DATABASE_DEFAULT     = c4.ReportingCurrency_4
	   AND RT2.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')

	WHERE  JournalSource IN ('PROMP','PROMC','PROMT')--- and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
	   AND SUB.Period  = @Period AND sub.SourceSystem = @SourceSystem
	   

	   END


   ----------

		
 
----- Update IBNR data and Swap the Amounts  for Singapore/HK/AOZ 

UPDATE SUB
   SET SUB.ReportingAmount_3 = SUB.Amount , SUB.Amount =
       CASE WHEN SUB.SourceSystem IN ('FIRSTGEN','PREMIUM') THEN  SUB.ReportingAmount_3 ELSE   CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
                               * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)) * SUB.OtherAmount AS DECIMAL(15, 2))END 
  FROM at.SubLedger_Sign SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.at.AccountingTreatmentCustomizations) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
    ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
 INNER JOIN at.AccountingTreatmentAmount c
    ON c.L01                                    = SUB.L_01 AND c.Source =sub.SourceSystem
   AND c.GD9 IS NULL
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
    ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = Amount_currencycode
   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')
 WHERE (JournalSource IN
(
'CATCO',
'IBMAL',
'IBMCE',
'IBMCL',
'IBMGR',
'IBMUL',
'IBQAL',
'IBQCL',
'IBQGR',
'IBQSW',
'PCIBM',
'PCIBQ',
'PMIBN',
'PQIBN',
'PROIM',
'PROIQ'
)
 OR JournalSource IN ('CASHR'))
   AND SUB.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency
   


   -------


   
   --- update ICP date for Singapore/HK/AOZ  after ICP caliculated 


   
   UPDATE sub SET  Sub.ReportingAmount_3 =0,Sub.ReportingAmount_4 =0 
  FROM at.SubLedger_Sign SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.at.AccountingTreatmentCustomizations) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  
 WHERE  JournalSource LIKE 'IC%' ---and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
   AND SUB.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency
   
   UPDATE sub SET  Sub.ReportingAmount_3 =Sub.Amount, Sub.Amount = CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))
            * Sub.Amount AS DECIMAL(15, 2))
  FROM at.SubLedger_Sign SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.at.AccountingTreatmentCustomizations) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
    ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
 INNER JOIN at.AccountingTreatmentAmount c
    ON c.L01                                    = SUB.L_01 AND c.Source =sub.SourceSystem
   AND c.GD9 IS NULL
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
    ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = Amount_currencycode
   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')
 WHERE  JournalSource LIKE 'IC%'--- and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
   AND SUB.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency

   
 
   --- update  Singapore/HK/AOZ  swap amount Vs Reporting Amount
 UPDATE sub SET Sub.Amount =sub.ReportingAmount_3 ,sub.ReportingAmount_3 =sub.Amount 
             
  FROM at.SubLedger_Sign SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.at.AccountingTreatmentCustomizations) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  INNER JOIN at.AccountingTreatmentAmount c
    ON c.L01                                    = SUB.L_01 AND c.Source =sub.SourceSystem
   AND c.GD9 IS NULL
  WHERE  JournalSource NOT IN
(
'CATCO',
'IBMAL',
'IBMCE',
'IBMCL',
'IBMGR',
'IBMUL',
'IBQAL',
'IBQCL',
'IBQGR',
'IBQSW',
'PCIBM',
'PCIBQ',
'PMIBN',
'PQIBN',
'PROIM',
'PROIQ'
) AND  JournalSource NOT LIKE 'IC%'  
  AND JournalSource NOT IN   ('CASHR')
   AND SUB.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency

/*************************************************************************************************************************************************************************/

/*************************************************************************************************************************************************************************/



/**************CASHR non Assia calculate Reporting Amount 3 from Otheramount***********************************************************************************************************************************************************/



IF @Frequency = 2 
 BEGIN
	 --------------------------------
	  create table #AT_MBU_ReportingCurrency
	  (MBU varchar(3),
	   L_01 varchar(3),
	   ReportingCurrency_3 varchar(3),
	   ReportingCurrency_4 varchar(3)
	  )

	  INSERT INTO #AT_MBU_ReportingCurrency
	  select 'EUC','ELO','EUR',NULL
	  union
	  select 'LYC','LSS','GBP','SGD'
	  union 
	  select 'SWC','SWC', 'CHF',null

	  UPDATE SUB
	SET Sub.ReportingAmount_3 = CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* Sub.OtherAmount AS DECIMAL(15, 2)) ,
		Sub.ReportingAmount_4 =  CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT2.ExchangeRate, 0)) AS FLOAT)) * Sub.OtherAmount AS DECIMAL(15, 2)) 
	  FROM at.SubLedger_Sign SUB
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
						Frequency
				   FROM Accounting.at.AccountingTreatmentCustomizations) a
		ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
		ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
	   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
	INNER JOIN (select distinct MBU,ReportingCurrency_3 from #AT_MBU_ReportingCurrency) c3
		ON c3.MBU                                    = SUB.LegalEntity 
	--   AND c.GD9 IS NULL
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
		ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = c3.ReportingCurrency_3
	   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')

	LEFT JOIN (select distinct MBU,L_01,ReportingCurrency_4 from #AT_MBU_ReportingCurrency) c4
		ON c4.MBU                                    = SUB.LegalEntity 
		and c4.L_01 = SUB.L_01

		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2
		ON RT2.ISOCode COLLATE DATABASE_DEFAULT     = c4.ReportingCurrency_4
	   AND RT2.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')

	WHERE  JournalSource LIKE 'CASHR%'--- and SUB.AccountingTreatmentID NOT IN (900014,900015,900194,900198)
	   AND SUB.Period  = @Period and sub.SourceSystem = @SourceSystem
	   and (sub.ReportingAmount_3 is not null or sub.ReportingAmount_4 is not null)


	INSERT INTO AT.SubLedger_Sign (OrigSubLedgerID,
									   AccountingTreatmentID,
									   Period,
									   AccountCode,
									   TransactionDate,
									   Amount,
									   DebitCredit,
									   ConversionCode,
									   ConversionRate,
									   OtherAmount,
									   JournalType,
									   JournalSource,
									   TransactionReference,
									   Description,
									   LegalEntity,
									   L_01,
									   L_02,
									   L_03,
									   L_04,
									   L_05,
									   L_06,
									   L_07,
									   L_08,
									   L_09,
									   L_10,
									   SubjectToPooling,
									   SubjectToICP,
									   SubjectToICPAssumption,
									   DueDate,
									   DateAdded,
									   CATA_LOB,
									   SourceSystem,
									   Policy_Number,
									   PaymentMethod,
									   ICPPercentage,
									   CommissionICPPercent,
									   FETICPPercent,
									   ReportingAmount_3,
									   ReportingAmount_4,
									   GeneralDesc,
									   GD9,
									   GD8,
									   GD7,
									   Frequency,
									   AT_RECON_ID)
	SELECT 99999999 AS SubLedgerID2,
		   AccountingTreatmentID,
		   Period,
		   70301 AS AccountCode,
		   TransactionDate,
	--       SUM(Amount) * -1,
		   0.01 * SIGN(SUM(ReportingAmount_3) * -1)  AS amount ,
	--		.01 as Amount, 
		   CASE
				WHEN SUM(ReportingAmount_3) * -1 > 0 THEN 'D'
				ELSE 'C' END AS DebitCredit,
		   'USD' ConversionCode,
		   ConversionRate,
		   0.01 * SIGN(SUM(ReportingAmount_3) * -1) AS otheramount,
		   JournalType,
		   JournalSource,
		   TransactionReference,
		   Description,
		   LegalEntity,
		   L_01,
		   L_02,
		   L_03,
		   L_04,
		   L_05,
		   L_06,
		   L_07,
		   L_08,
		   L_09,
		   L_10,
		   SubjectToPooling,
		   SubjectToICP,
		   SubjectToICPAssumption,
		   DueDate,
		   GETDATE() DateAdded,
		   CATA_LOB,
		   SourceSystem,
		   Policy_Number,
		   PaymentMethod,
		   ICPPercentage,
		   CommissionICPPercent,
		   FETICPPercent,
		   Sum(ReportingAmount_3) *  -1 AS ReportingAmount_3,
		   Sum(ReportingAmount_4) *  -1  AS ReportingAmount_4,
		   GeneralDesc,
		   GD9,
		   GD8,
		   GD7,
		   Frequency, 0 as AT_RECON_ID
	  FROM at.SubLedger_Sign
	 WHERE SourceSystem  = @SourceSystem -- doing only for TIRS 
	 --AND SourceSystem =@SourceSystem
	 AND Frequency=@Frequency
	   AND Period        = @Period
	   AND JournalSource = 'cashr'
	   AND LegalEntity IN ('LYC','EUC','SWC')
	 GROUP BY AccountingTreatmentID,
			  Period,
			  TransactionDate,
			  ConversionRate,
			  JournalType,
			  JournalSource,
			  TransactionReference,
			  Description,
			  LegalEntity,
			  L_01,
			  L_02,
			  L_03,
			  L_04,
			  L_05,
			  L_06,
			  L_07,
			  L_08,
			  L_09,
			  L_10,
			  SubjectToPooling,
			  SubjectToICP,
			  SubjectToICPAssumption,
			  DueDate,
			  CATA_LOB,
			  SourceSystem,
			  Policy_Number,
			  PaymentMethod,
			  ICPPercentage,
			  CommissionICPPercent,
			  FETICPPercent,
			  GeneralDesc,
			  GD9,
			  GD8,
			  GD7,	
			  Frequency
	HAVING (SUM(ReportingAmount_3) <> 0 or SUM(ReportingAmount_3) <> 0)



UPDATE a
SET OtherAmount=0.01
--select * 
FROM AT.SubLedger_Sign a
 WHERE SourceSystem  = 'GENIUS' -- doing only for TIRS 
   AND Period        = @Period
--   AND JournalSource = 'cashr'
   AND LegalEntity IN ('LYC' ,'EUC','SWC')
   AND AccountingTreatmentID = 900523
--   and OrigSubLedgerID = 99999999 --and AccountCode = '70301'
   AND OtherAmount=0


   END


 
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
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency AND (ISNULL(sub.AMOUNT,0) = 0 AND (ISNULL(sub.OTHERAMOUNT,0) <>0 OR ISNULL(sub.ReportingAmount_3,0) <> 0 OR ISNULL(sub.ReportingAmount_4,0) <> 0)))
 
BEGIN 

-- added to fix sign issue on Zero USD amount
		UPDATE a
			SET a.DebitCredit = b.CreditDebit
			-- a.OtherAmount = a.OtherAmount * -1
			--,a.ReportingAmount_3 = a.ReportingAmount_3 * -1
			--,a.ReportingAmount_4 = a.ReportingAmount_4 * -1
		-- SELECT b.CreditDebit,b.ContraCreditDebit,a.DebitCredit,a.OtherAmount * -1,a.ReportingAmount_3 * -1, a.ReportingAmount_4 * -1
		FROM Accounting.at.SubLedger_Sign   a
		INNER JOIN at.AccountingTreatmentControl b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
		WHERE
		
		   a.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR a.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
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
		--INNER JOIN at.AccountingTreatmentControl b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
		WHERE
		
		   a.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR a.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency
	AND  (ISNULL(AMOUNT,0) = 0 AND (ISNULL(OTHERAMOUNT,0) <>0 OR ISNULL(ReportingAmount_3,0) <> 0 OR ISNULL(ReportingAmount_4,0) <> 0)) 
		
END 

/*************************************************************************************************************************************************************************/



/***************************************************************************************************************************************************/
--Balance Cash AT Amount to FX account
/*****************************************************************************************************************************************************/
 
INSERT INTO at.SubLedger_Sign
        ( OrigSubLedgerID ,
          AccountingTreatmentID ,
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
          DueDate ,
          DateAdded ,
          CATA_LOB ,
          SourceSystem ,
          Policy_Number ,
          PaymentMethod ,
          ICPPercentage ,
          CommissionICPPercent ,
          FETICPPercent ,
          ReportingAmount_3 ,
          ReportingAmount_4 ,
          GeneralDesc ,
          GD9 ,
          Frequency,GD8,GD7,AT_RECON_ID
        )


SELECT  99999999  AS SubLedgerID2,
          AccountingTreatmentID ,
          Period ,
         70301 AS  AccountCode ,
          TransactionDate ,
          SUM(amount) * -1   AS Amount ,
         CASE WHEN SUM(amount * -1) > 0 THEN 'D'
                     ELSE  'C'       END AS DebitCredit  ,
         'USD' ConversionCode ,
          ConversionRate ,
          0.00   AS otheramount  ,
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
          DueDate ,
         GETDATE() DateAdded ,
          CATA_LOB ,
          SourceSystem ,
          Policy_Number ,
          PaymentMethod ,
          ICPPercentage ,
          CommissionICPPercent ,
          FETICPPercent ,
            0.01  * SIGN(SUM(Amount) * -1 )   AS ReportingAmount_3 ,
          0 AS  ReportingAmount_4 ,
          GeneralDesc ,
          GD9 ,
          Frequency,GD8,GD7,AT_RECON_ID
  FROM at.SubLedger_Sign WHERE SourceSystem =@SourceSystem AND Period =@Period AND JournalSource ='cashr'
  AND Frequency =@Frequency
    AND LegalEntity IN ('ASC','APC','AUC','AHC') AND SourceSystem NOT IN ('FIRSTGEN','PREMIUM')
	AND GeneralDesc NOT IN ('EBAO')
GROUP BY   AccountingTreatmentID ,
          Period ,  
         
          TransactionDate ,         
          
          ConversionRate ,
          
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
          DueDate ,
          
          CATA_LOB ,
          SourceSystem ,
          Policy_Number ,
          PaymentMethod ,
          ICPPercentage ,
          CommissionICPPercent ,
          FETICPPercent , 
          GeneralDesc ,
          GD9 ,
          Frequency,GD8,GD7,AT_RECON_ID
HAVING  SUM(amount)  <> 0  
--- this Will delete the US ICP data
/*-- Enabling US ICP
Delete 
at.SubLedger_Sign  WHERE JournalSource  LIKE'%IC%' AND  SourceSystem =@SourceSystem AND Period =@Period  
  AND Frequency =@Frequency AND   (L_01 LIKE 'U%' OR GD9 LIKE 'U%' )  

*/
-------------update Transref for TIRSCeded
UPDATE a
	SET TransactionReference = b.SUNTransactionReference  
	from AT.subledger_sign a
	inner join  dbo.TransactionReferenceMapping b on 
	a.TransactionReference = b.SourceTransactionReference
	where Period = @Period 
	and SourceSystem = 'TIRS'
	and AccountingTreatmentID between 900450 and 900467


	
--------------Below inserts to be added , and finalize the new proc - FSL

       Insert into AT.SUBLEDGER_sign
(OrigSubLedgerID, AccountingTreatmentID  ,Period       ,AccountCode  ,TransactionDate     ,Amount       ,DebitCredit  ,ConversionCode      ,ConversionRate      ,OtherAmount  ,JournalType       ,JournalSource       ,TransactionReference      ,
Description   ,LegalEntity  ,L_01  ,L_02  ,L_03  ,L_04  ,L_05  ,L_06  ,L_07  ,L_08  ,L_09  ,L_10       ,SubjectToPooling    ,SubjectToICP ,SubjectToICPAssumption    ,DueDate      ,DateAdded       ,CATA_LOB     ,SourceSystem ,Policy_Number       ,
PaymentMethod ,ICPPercentage       ,CommissionICPPercent      ,FETICPPercent       ,ReportingAmount_3       ,ReportingAmount_4   ,GeneralDesc  ,GD9   ,Frequency    ,GD8   ,GD7,AT_RECON_ID)

select OrigSubLedgerID,900533 AccountingTreatmentID    ,Period       ,CASE WHEN AccountCode = '14001' THEN '52021' 
                                                                            WHEN AccountCode = '40101'  THEN AccountCode END  AccountCode,
TransactionDate      ,Amount       ,DebitCredit  ,ConversionCode      ,ConversionRate      ,OtherAmount       ,'ZSTAT' JournalType ,JournalSource       ,TransactionReference      ,
Description   ,LegalEntity  ,L_01  ,L_02  ,L_03  ,L_04  ,L_05  ,L_06  ,L_07  ,L_08  ,L_09  ,L_10       ,SubjectToPooling    ,SubjectToICP ,SubjectToICPAssumption    ,DueDate      ,DateAdded       ,CATA_LOB     ,SourceSystem ,Policy_Number       ,
PaymentMethod ,ICPPercentage       ,CommissionICPPercent      ,FETICPPercent       ,ReportingAmount_3       ,ReportingAmount_4   ,GeneralDesc  ,GD9   ,Frequency    ,GD8   ,GD7,AT_RECON_ID
from 
AT.SUBLEDGER_sign
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900501) -- and ACCOUNTCODE= '14001'-- ,900502,900525,900527)
and SourceSystem = @SourceSystem -- in ('GENIUS','STEADFAST')--  @SourceSystem
------------------------------------------------------------------------------------------------------------------------------------------
Insert into AT.SUBLEDGER_sign
(OrigSubLedgerID,AccountingTreatmentID   ,Period       ,AccountCode  ,TransactionDate     ,Amount       ,DebitCredit  ,ConversionCode      ,ConversionRate      ,OtherAmount  ,JournalType       ,JournalSource       ,TransactionReference      ,
Description   ,LegalEntity  ,L_01  ,L_02  ,L_03  ,L_04  ,L_05  ,L_06  ,L_07  ,L_08  ,L_09  ,L_10       ,SubjectToPooling    ,SubjectToICP ,SubjectToICPAssumption    ,DueDate      ,DateAdded       ,CATA_LOB     ,SourceSystem ,Policy_Number       ,
PaymentMethod ,ICPPercentage       ,CommissionICPPercent      ,FETICPPercent       ,ReportingAmount_3       ,ReportingAmount_4   ,GeneralDesc  ,GD9   ,Frequency    ,GD8   ,GD7,AT_RECON_ID)

select OrigSubLedgerID,900534 AccountingTreatmentID    ,Period       ,CASE WHEN AccountCode = '52021' THEN '14001' 
                                                                            WHEN AccountCode = '26426'  THEN AccountCode END  AccountCode,
TransactionDate      ,Amount       ,DebitCredit  ,ConversionCode      ,ConversionRate      ,OtherAmount       ,'FEED' JournalType  ,JournalSource       ,TransactionReference      ,
Description   ,LegalEntity  ,L_01  ,L_02  ,L_03  ,L_04  ,L_05  ,L_06  ,L_07  ,L_08  ,L_09  ,L_10       ,SubjectToPooling    ,SubjectToICP ,SubjectToICPAssumption    ,DueDate      ,DateAdded       ,CATA_LOB     ,SourceSystem ,Policy_Number       ,
PaymentMethod ,ICPPercentage       ,CommissionICPPercent      ,FETICPPercent       ,ReportingAmount_3       ,ReportingAmount_4   ,GeneralDesc  ,GD9   ,Frequency    ,GD8   ,GD7,AT_RECON_ID
from 
AT.SUBLEDGER_sign
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900525) -- and ACCOUNTCODE= '14001'-- ,900502,900525,900527)
and SourceSystem = @SourceSystem -- in ('GENIUS','STEADFAST')--  @SourceSystem

---------------------------
DELETE FROM 
AT.SUBLEDGER_sign
WHERE PERIOD =@Period AND DESCRIPTION LIKE '%FSL%'
and AccountingTreatmentID in (900501,900525) -- and ACCOUNTCODE= '14001'-- ,900502,900525,900527)
and SourceSystem = @SourceSystem -- in ('GENIUS','STEADFAST')--  @SourceSystem



--------------------FSL ENDS --------------------------------------------------------------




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
	@ps_parameter=@SourceSystem

	END TRY
	BEGIN CATCH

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
	@ps_parameter=@SourceSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH







