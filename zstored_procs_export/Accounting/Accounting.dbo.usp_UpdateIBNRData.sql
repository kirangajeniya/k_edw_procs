-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_UpdateIBNRData




CREATE PROCEDURE [dbo].[usp_UpdateIBNRData] 
(
@Period VARCHAR(7) ,
@SourceSystem varchar(25) = null,
@Frequency INT
)

AS 

	/*************************************************************************************************************************************
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2024-07-17	Pratik A.		 Added Update Statement Block for the reporting amount 0 as per req given in SF-219
	**		2024-08-15	Kanagavel A.	 Reporting amount 0 cases for DNC for all accounts
	**************************************************************************************************************************************/	  

BEGIN TRY
		DECLARE @vsPrintMessage varchar(255)


-- DELETE data FROM SUBLEDGER_V6_SIGN
IF (@SourceSystem = 'TIRS')
BEGIN
	UPDATE a
	SET TransactionReference = b.SUNTransactionReference  
	from subledger_V6 a
	inner join  dbo.TransactionReferenceMapping b on 
	a.TransactionReference = b.SourceTransactionReference
	where Period = @Period
	and SourceSystem = 'TIRS'
	and AccountingTreatmentID in (100401,100402,100403,100405,100407,100408,100409,100421,100422,100423,100424,100425,100426,100427,100428,100429,100430,100431,100432,100433,100434,100435)
END

DELETE s
FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN] s 
INNER JOIN Accounting.admin.AccountingTreatmentCustomizations_V6 a
ON a.AccountingTreatmentID = s.AccountingTreatmentID
WHERE s.Period= @Period 
AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
AND a.Frequency = @Frequency

IF (@SourceSystem = 'DRAGON' and @Frequency=2)

BEGIN


EXEC [dbo].[usp_TPA_Lossess_AT_100007_v6] @Period

END

UPDATE  dbo.SubLedger_V6 SET L_07 =REPLACE(SUBSTRING(ISNULL(L_07,''),1,3)  ,'Z','9')+SUBSTRING(ISNULL(L_07,''),4,3) 
 WHERE L_07 IS NOT NULL and Period= @Period 

/*************************************************************************************************************************************************************************/
												/**Start Code for delete transactions with if Zero Amount,and XPF  **/	
/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM dbo.SUBLEDGER_V6  WHERE ISNULL(AMOUNT,0) = 0 AND ConversionCode = 'XPF' and period = @Period)

DELETE FROM dbo.SUBLEDGER_V6  WHERE ISNULL(AMOUNT,0) = 0 AND ConversionCode = 'XPF' and period = @Period 

/*************************************************************************************************************************************************************************/
												/**END Code for delete delete transactions with if Zero Amount,and XPF **/	
/*************************************************************************************************************************************************************************/

/*************************************************************************************************************************************************************************/
												/**Start - update IRR/FRF  **/	
/*************************************************************************************************************************************************************************/
			
IF EXISTS (SELECT * FROM dbo.SUBLEDGER_V6  WHERE  ConversionCode in ('IRR','FRF') and period = @Period)

UPDATE  a
SET OtherAmount = Amount ,
ConversionCode = 'USD'
FROM dbo.SUBLEDGER_V6  a
WHERE  ConversionCode in ('IRR','FRF')  and period = @Period 

/*************************************************************************************************************************************************************************/
												/**END - update IRR/FRF  **/	
/*************************************************************************************************************************************************************************/

UPDATE  a
SET Description= 'Surcharges - DRAGON'
FROM dbo.SUBLEDGER_V6  a
WHERE  AccountingTreatmentID = 100024  and period = @Period 

update a  set   SubjectToPooling = 1
from subledger_v6 a

   where period = @Period 
  and L_01 = 'UDV'

Update a 
set ReportingAmount_3  = OtherAmount
from SubLedger_V6 a
where --AccountCode = '14001' 
period = @Period 
--and JournalSource='PREM'
and LegalEntity ='UDN'
and OtherAmount != ReportingAmount_3 
and ReportingAmount_3  is not null 
and ConversionCode='CAD'

--------------------------For LYC & GBP update Value 3 with Value 1--------- 
Update a 
set ReportingAmount_3  = OtherAmount
from SubLedger_V6 a
where --AccountCode = '14001' 
period = @Period 
and JournalSource = 'MSCWO'
and LegalEntity='LYC'
and SourceSystem ='OPENBOX'
and ConversionCode = 'GBP'
and OtherAmount != ReportingAmount_3 
and ReportingAmount_3  is not null 

/*************************************************************************************************************************************************************************/
												/**Start - update TransactionDate  **/	
/*************************************************************************************************************************************************************************/

UPDATE  a
SET TransactionDate = Cast ( Left(PERIOD,4) + Right (PERIOD,2) + '01' as int)  
FROM dbo.SUBLEDGER_V6  a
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
FROM dbo.SUBLEDGER_V6  a
where a.JournalType IN ( 'ZSTAT','ZSTTA')
AND LegalEntity = 'USC'
and period = @Period 
--and [JOURNALSOURCE] like '%IB%'


update a
SET JournalType='FEED'
from subledger_v6 a
where period = @Period and sourcesystem ='TIRS'
and L_02 = 'RFV'
and accountingtreatmentId = 100401
and AccountCode in ('51001','20401')

                                                                                  /**END - remove StateCode **/ 
/*************************************************************************************************************************************************************************/




IF EXISTS (SELECT  * FROM TEMPDB.DBO.SYSOBJECTS O    WHERE O.XTYPE IN ('U')   AND O.ID = OBJECT_ID(N'TEMPDB..#SUBLEDGER_V6_SIGN')
			)
			DROP TABLE #SUBLEDGER_V6_SIGN;

--INSERT INTO Accounting.[DBO].[SUBLEDGER_V6_SIGN]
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
					,[GD9],[GD8]
					,a.[Frequency]
	INTO #SUBLEDGER_V6_SIGN
--  FROM Accounting.[DBO].[SUBLEDGER_V6]
	FROM Accounting.[DBO].[SUBLEDGER_V6] s 
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,Frequency FROM Accounting.admin.AccountingTreatmentCustomizations_V6) a
	ON a.AccountingTreatmentID = s.AccountingTreatmentID
	WHERE s.Period= @Period 
	AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
	AND a.Frequency = @Frequency

			/***********************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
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
		INNER JOIN admin.AccountingTreatmentControl_V6 b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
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
				,[GD9],[GD8]
				,[Frequency]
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
				,[GD9],[GD8]
				,[Frequency]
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
					,[GD9],[GD8]
					,[Frequency])
 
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
					,[GD9] ,[GD8]
					,[Frequency]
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

	INSERT INTO Accounting.[DBO].[SUBLEDGER_V6_SIGN]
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
					,[GD9],[GD8]
					,[Frequency])
 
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
					,[GD9] ,[GD8]
					,[Frequency]
		FROM  #SUBLEDGER_V6_SIGN       




----- Update IBNR data and Swap the Amounts  for Singapore/HK/AOZ 

UPDATE SUB
   SET SUB.ReportingAmount_3 = SUB.Amount,
       SUB.Amount = CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
                               * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)) * SUB.OtherAmount AS DECIMAL(15, 2))
  FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN] SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.admin.AccountingTreatmentCustomizations_V6) a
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
 WHERE (  JournalSource  IN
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
) OR JournalSource IN ('CASHR'))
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
   
   UPDATE sub SET  Sub.ReportingAmount_3 =Sub.Amount, Sub.Amount = CAST((CAST(IIF(Sub.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))
            * Sub.Amount AS DECIMAL(15, 2))
  FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN] SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.admin.AccountingTreatmentCustomizations_V6) a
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
 WHERE  JournalSource LIKE 'IC%'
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
             
  FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN] SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.admin.AccountingTreatmentCustomizations_V6) a
    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
  INNER JOIN at.AccountingTreatmentAmount c
    ON c.L01                                    = SUB.L_01 AND c.Source =sub.SourceSystem
   AND c.GD9 IS NULL
  WHERE   JournalSource NOT IN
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
) AND  JournalSource NOT LIKE 'IC%'   AND  JournalSource NOT  IN ('CASHR')
   AND SUB.Period  = @Period
   AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR SUB.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END ))
   AND a.Frequency = @Frequency

/**************CASHR non Asia calculate Reporting Amount 3 from Otheramount***********************************************************************************************************************************************************/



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
	  FROM dbo.SubLedger_V6_Sign SUB
	INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
						Frequency
				   FROM Accounting.admin.AccountingTreatmentCustomizations_v6) a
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

--insert CASH FX unblanace ammount  for LYC efficiencies only reporting amount change 



INSERT INTO dbo.SubLedger_V6_Sign (OrigSubLedgerID,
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
                                   GD9,[GD8],
                                   Frequency)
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
       GD9,[GD8],
       Frequency
  FROM dbo.SubLedger_V6_Sign
 WHERE SourceSystem  = 'Tirs' -- doing only for TIRS 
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
          GD9,[GD8],
          Frequency
HAVING (SUM(ReportingAmount_3) <> 0 or SUM(ReportingAmount_3) <> 0)

update a
set OtherAmount=0.01
FROM dbo.SubLedger_V6_Sign a
 WHERE SourceSystem  = 'TIRS' -- doing only for TIRS 
 --AND SourceSystem =@SourceSystem
 AND Frequency=2
   AND Period        = @Period
--   AND JournalSource = 'cashr'
   AND LegalEntity IN ('LYC' ,'EUC','SWC')
--   and AccountingTreatmentID = 100434
--   and OrigSubLedgerID = 99999999 --and AccountCode = '70301'
   and OtherAmount=0


   END

--insert CASH FX unblanace ammount 


INSERT INTO dbo.SubLedger_V6_Sign (OrigSubLedgerID,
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
                                   GD9,[GD8],
                                   Frequency)
SELECT 99999999 AS SubLedgerID2,
       AccountingTreatmentID,
       Period,
       70301 AS AccountCode,
       TransactionDate,
       SUM(Amount) * -1,
       CASE
            WHEN SUM(Amount) * -1 > 0 THEN 'D'
            ELSE 'C' END AS DebitCredit,
       'USD' ConversionCode,
       ConversionRate,
       0.00 AS otheramount,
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
       0.01 * SIGN(SUM(Amount) * -1) AS ReportingAmount_3,
       0 AS ReportingAmount_4,
       GeneralDesc,
       GD9,[GD8],
       Frequency
  FROM dbo.SubLedger_V6_Sign
 WHERE SourceSystem  = 'Tirs' -- doing only for TIRS 
 AND SourceSystem =@SourceSystem
 AND Frequency=@Frequency
   AND Period        = @Period
   AND JournalSource = 'cashr'
   AND LegalEntity IN ('ASC','APC','AUC','AHC')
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
          GD9,[GD8],
          Frequency
HAVING SUM(Amount) <> 0;

---Balnace Reporting amount2



--INSERT INTO dbo.SubLedger_V6_Sign (OrigSubLedgerID,
--                                   AccountingTreatmentID,
--                                   Period,
--                                   AccountCode,
--                                   TransactionDate,
--                                   Amount,
--                                   DebitCredit,
--                                   ConversionCode,
--                                   ConversionRate,
--                                   OtherAmount,
--                                   JournalType,
--                                   JournalSource,
--                                   TransactionReference,
--                                   Description,
--                                   LegalEntity,
--                                   L_01,
--                                   L_02,
--                                   L_03,
--                                   L_04,
--                                   L_05,
--                                   L_06,
--                                   L_07,
--                                   L_08,
--                                   L_09,
--                                   L_10,
--                                   SubjectToPooling,
--                                   SubjectToICP,
--                                   SubjectToICPAssumption,
--                                   DueDate,
--                                   DateAdded,
--                                   CATA_LOB,
--                                   SourceSystem,
--                                   Policy_Number,
--                                   PaymentMethod,
--                                   ICPPercentage,
--                                   CommissionICPPercent,
--                                   FETICPPercent,
--                                   ReportingAmount_3,
--                                   ReportingAmount_4,
--                                   GeneralDesc,
--                                   GD9,[GD8],
--                                   Frequency)
--SELECT 99999999 AS SubLedgerID2,
--       AccountingTreatmentID,
--       Period,
--       70301 AS AccountCode,
--       TransactionDate,
--       0.01 * SIGN(SUM(ReportingAmount_3) * -1)  AS amount ,
--       CASE
--            WHEN SUM(ReportingAmount_3) * -1 > 0 THEN 'D'
--            ELSE 'C' END AS DebitCredit,
--       'USD' ConversionCode,
--       ConversionRate,
--       0.01 * SIGN(SUM(ReportingAmount_3) * -1) AS otheramount,
--       JournalType,
--       JournalSource,
--       TransactionReference,
--       Description,
--       LegalEntity,
--       L_01,
--       L_02,
--       L_03,
--       L_04,
--       L_05,
--       L_06,
--       L_07,
--       L_08,
--       L_09,
--       L_10,
--       SubjectToPooling,
--       SubjectToICP,
--       SubjectToICPAssumption,
--       DueDate,
--       GETDATE() DateAdded,
--       CATA_LOB,
--       SourceSystem,
--       Policy_Number,
--       PaymentMethod,
--       ICPPercentage,
--       CommissionICPPercent,
--       FETICPPercent,
--     SUM(ReportingAmount_3) *1  AS ReportingAmount_3,
--       0 AS ReportingAmount_4,
--       GeneralDesc,
--       GD9,[GD8],
--       Frequency
--  FROM dbo.SubLedger_V6_Sign
-- WHERE SourceSystem  = 'Tirs' -- doing only for TIRS 
-- AND SourceSystem =@SourceSystem
-- AND Frequency=@Frequency
--   AND Period        = @Period
--   AND JournalSource = 'cashr'
--   AND LegalEntity IN ('ASC','APC','AUC','AHC')
-- GROUP BY AccountingTreatmentID,
--          Period,
--          TransactionDate,
--          ConversionRate,
--          JournalType,
--          JournalSource,
--          TransactionReference,
--          Description,
--          LegalEntity,
--          L_01,
--          L_02,
--          L_03,
--          L_04,
--          L_05,
--          L_06,
--          L_07,
--          L_08,
--          L_09,
--          L_10,
--          SubjectToPooling,
--          SubjectToICP,
--          SubjectToICPAssumption,
--          DueDate,
--          CATA_LOB,
--          SourceSystem,
--          Policy_Number,
--          PaymentMethod,
--          ICPPercentage,
--          CommissionICPPercent,
--          FETICPPercent,
--          GeneralDesc,
--          GD9,[GD8],
--          Frequency
--HAVING SUM(ReportingAmount_3) <> 0;



/*************************************************************************************************************************************************************************/


/*************************************************************************************************************************************************************************/
												/** Start Code for Zero USD Amount **/	
/*************************************************************************************************************************************************************************/


--Delete 
--dbo.SubLedger_V6_Sign  WHERE JournalSource  LIKE'%IC%' AND  SourceSystem =@SourceSystem AND Period =@Period  
--  AND Frequency =@Frequency AND   (L_01 LIKE 'U%' OR GD9 LIKE 'U%' OR  GD9 = 'DNC' OR  L_01 = 'DNC')


DELETE s FROM  dbo.SubLedger_V6_Sign S  INNER JOIN admin.AccountingTreatmentCustomizations_V6   C ON C.AccountingTreatmentID = S.AccountingTreatmentID AND C.Frequency = S.Frequency INNER JOIN admin.AccountingTreatment_V6  A ON A.AccountingTreatmentID = C.AccountingTreatmentID   WHERE C.JournalSource LIKE 'IC%'
AND A.SubjectArea ='ICP' AND  (L_01 LIKE 'U%' OR GD9 LIKE 'U%' OR  GD9 = 'DNC' OR  L_01 = 'DNC')
AND   ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
      OR s.SourceSystem IN ( CASE
                                    WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
                               CASE
                                    WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
                                    ELSE @SourceSystem END )) AND s.Period =@Period  
AND S.SourceSystem  in ('OPENBOX')  --- New condtion added to remove TIRS and OPENBOX US ICP , all ICPs are enabled for US, only delete Openbox
 
IF EXISTS (SELECT sub.AccountingTreatmentID FROM   Accounting.[DBO].[SUBLEDGER_V6_SIGN] SUB
 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
                    Frequency
               FROM Accounting.admin.AccountingTreatmentCustomizations_V6) a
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
		FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN]   a
		INNER JOIN admin.AccountingTreatmentControl_V6 b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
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
		 FROM Accounting.[DBO].[SUBLEDGER_V6_SIGN]   a
		INNER JOIN admin.AccountingTreatmentControl_V6 b on b.AccountingTreatmentID= a.AccountingTreatmentID AND b.AccountCode = a.AccountCode 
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

--2024-07-17	Pratik A. -> Added Update Statement Block for the reporting amount 0 as per req given in SF-219 
--BEGIN

UPDATE dbo.SubLedger_V6_Sign
	SET ReportingAmount_3 = CASE WHEN Amount <0 THEN -0.01 ELSE 0.01 END
WHERE 
  AccountCode IN   (   '52601','22001','52401','15001'
					,'21001','14401','41001','41201')
AND L_01 = 'DNC'
AND ReportingAmount_3 = 0.000
AND Period = @Period

--END
--GO


/***********************************************************************************************************************************************************************/


END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH


