-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Procede_AAO_Fixes_v6




CREATE  PROCEDURE  [dbo].[usp_Procede_AAO_Fixes_v6] @Period VARCHAR(7) AS 
BEGIN TRY

			-- Storage area for error messages
				DECLARE @vsPrintMessage varchar(255)

				--	Get rid of performance killing displays
				SET		nocount ON
	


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
												/**Start - Procede Sign Fix**/	
/*************************************************************************************************************************************************************************/

			SELECT [SubLedgerID]				,
			[ACCOUNTINGTREATMENTID]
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

				into #tempsign

			FROM SubLedger_V6  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
																(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0))) --and  PERIOD =@Period 
 and period = @Period --2018001
and sign(amount)!=sign(otheramount)
and AccountingTreatmentID in (100251,100254)
and (amount) !=0.00
			UNION ALL


			SELECT [SubLedgerID]				,
			[ACCOUNTINGTREATMENTID]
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
--				,[Frequency]
			FROM SubLedger_V6  WHERE ((AMOUNT < 0 AND (OTHERAMOUNT >0 OR ReportingAmount_3 > 0 OR ReportingAmount_4 > 0)) OR   
																(AMOUNT > 0 AND (OTHERAMOUNT < 0 OR ReportingAmount_3 < 0 OR ReportingAmount_4 < 0))) --and PERIOD =@Period 
and period = @Period -- 2018001
and sign(amount)!=sign(otheramount)
and AccountingTreatmentID in (100251,100254)
and (amount) !=0.00



INSERT INTO Accounting.[DBO].[SUBLEDGER_V6]
					([ACCOUNTINGTREATMENTID]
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
					)

SELECT  --[SubLedgerID]				,
			[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE]	 
				,AMOUNT
				,[DEBITCREDIT]
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	 	  
				, OTHERAMOUNT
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
				, REPORTINGAMOUNT_3
				, REPORTINGAMOUNT_4
				,[GENERALDESC]
				,[GD9],[GD8]
--				,[Frequency]
			FROM #tempsign 


INSERT INTO DBO.SUBLEDGER_PROCEDE
			SELECT [SubLedgerID]				,
			[ACCOUNTINGTREATMENTID]
				,[PERIOD]
				,[ACCOUNTCODE]
				,[TRANSACTIONDATE] 
	 			,AMOUNT 
				,DEBITCREDIT
				,[CONVERSIONCODE]
				,[CONVERSIONRATE]	
				, OTHERAMOUNT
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
				,REPORTINGAMOUNT_3
				,REPORTINGAMOUNT_4
				,[GENERALDESC]
				,[GD9],[GD8]

			FROM SubLedger_V6  
			WHERE SubLedgerID in (select distinct subledgerID from #tempsign )

DELETE FROM SubLedger_V6
			where SubLedgerID in (select distinct subledgerID from #tempsign )



/*************************************************************************************************************************************************************************/
												/**END - Procede Sign Fix**/	
/*************************************************************************************************************************************************************************/


--To Fix procede cash debit credit issues for USD amount 0 cases 

			IF EXISTS (SELECT AccountingTreatmentID 
						FROM Accounting.dbo.SubLedger_V6  
						WHERE (ISNULL(AMOUNT,0) = 0 AND (ISNULL(OTHERAMOUNT,0) <>0 OR ISNULL(ReportingAmount_3,0) <> 0 OR ISNULL(ReportingAmount_4,0) <> 0))
						AND UPPER(SourceSystem) IN  ( 'GENIUS','FIRSTGEN','Openbox','Premium')
						AND Period  = @Period
						 AND 1= CASE WHEN DebitCredit='D' AND OtherAmount <0 THEN 1
								WHEN DebitCredit='C' AND OtherAmount >0 THEN 1
								ELSE 0 END 
						AND AccountingTreatmentID = 100251	)
			 
			BEGIN 
			 

			-- added to fix sign issue on Zero USD amount
			--for 100251 debit multiplier is 1 and credit multiplier is -1
					UPDATE a
						SET a.DebitCredit = CASE WHEN DebitCredit='D' AND OtherAmount <0 THEN 'C'
											WHEN DebitCredit='C' AND OtherAmount >0 THEN 'D' END 
					-- SELECT b.CreditDebit,b.ContraCreditDebit,a.DebitCredit,a.OtherAmount * -1,a.ReportingAmount_3 * -1, a.ReportingAmount_4 * -1
					FROM Accounting.dbo.SubLedger_V6  a 
					WHERE (AMOUNT = 0 AND (OTHERAMOUNT <>0 OR ReportingAmount_3 <> 0 OR ReportingAmount_4 <> 0))
					AND a.AccountingTreatmentID = 100251
					 AND 1= CASE WHEN DebitCredit='D' AND OtherAmount <0 THEN 1
								WHEN DebitCredit='C' AND OtherAmount >0 THEN 1
								ELSE 0 END 
					AND  Period        = @Period 
					AND UPPER(SourceSystem) IN  ( 'GENIUS','FIRSTGEN','Openbox','Premium')					

					
			END 

			----------------------@1----------------------------
			--  update a 
			--set AccountCode  ='29105'
			----select * 
			-- from admin.AccountingTreatmentControl_V6 a 
			-- where AccountCode  ='29120'
			-- and LegalEntity = 'ASC'
			----------------------End @1----------------------------


			  UPDATE SUB
			   SET SUB.ReportingAmount_3 = SUB.Amount,
				   SUB.Amount = CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
										   * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)) * SUB.OtherAmount AS DECIMAL(15, 2))

			--select  Legalentity,sub.ConversionCode,SUB.ReportingAmount_3,SUB.ReportingAmount_4 , SUB.Amount,
			--       SUB.Amount , CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
			--                               * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)) * SUB.OtherAmount AS DECIMAL(15, 2))
			  FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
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
			WHERE  JournalSource IN ('PAYMT','RECBL','PROWI')
			   AND SUB.Period  = @Period --'2017003'
			--   AND ( NULLIF(LTRIM(RTRIM('Genius')), '') IS NULL
				  AND UPPER(SUB.SourceSystem) IN  ( 'GENIUS','FIRSTGEN','Openbox','Premium') 
			   AND a.Frequency = 2

--------------------------------------------------------------------------------------------------------------------------------------------------------------------

				UPDATE SUB
			   SET SUB.ReportingAmount_4 = Null

			  FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
			  where AccountingTreatmentID in (100251,100254) and SUB.ReportingAmount_4 is not  Null
			  AND SUB.Period  = @Period --'2017003'
			  and Legalentity = 'AHC'

			--select * 
			--    FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
			--  where AccountingTreatmentID in (100251,100254) --and SUB.ReportingAmount_4 is not  Null
			--  AND SUB.Period  = '2017003'
			--  and L_01 = 'ASP'

			 -- Need to update the source data for bank Desc where is it coming as ASP

--------------------------------------------------------------------------------------------------------------------------------------------------------------------

			UPDATE SUB
			   SET L_01 = 'ASC',
			   LegalEntity = 'ASC'
			FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
			  where AccountingTreatmentID in (100251,100254) --and SUB.ReportingAmount_4 is not  Null
			  AND SUB.Period  = @Period--'2017003'
			  and L_01 = 'ASP'

			  -- updated the Control table with this account code  @1
--------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
			  UPDATE SUB
			   SET AccountCode  ='29105'
			--select * 
			 FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
			  where AccountingTreatmentID in (100251) -- ,100254) --and SUB.ReportingAmount_4 is not  Null
			  AND SUB.Period  = @Period-- '2017003'
			--  and L_01 = 'ASP'
			and   AccountCode  ='29120'
			and LegalEntity = 'ASC'
*/
			-- Need to update the source data for bank Desc where is it coming as 10233
--------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
			   UPDATE SUB
			   SET AccountCode  ='10719'
			--select * 
			 FROM Accounting.[DBO].[SUBLEDGER_V6] SUB
			  where AccountingTreatmentID in (100251) -- ,100254) --and SUB.ReportingAmount_4 is not  Null
			  AND SUB.Period  = @Period --'2017003'
			--  and L_01 = 'ASP'
			and   AccountCode  ='10233'
			and LegalEntity = 'ASC'
*/
--------------------------------------------------------------------------------------------------------------------------------------------------------------------
--SF-178 Update amount to 0.01 when otheramount is non zero and amount is zero
	UPDATE SUB
			   SET sub.Amount = CASE WHEN ISNULL(sub.otheramount,0) = 0 THEN 
						CASE WHEN ISNULL(sub.ReportingAmount_3,0) = 0 THEN SIGN(sub.ReportingAmount_4) * 0.01
							 ELSE SIGN(sub.ReportingAmount_3) * 0.01 END 
					  ELSE SIGN(sub.OtherAmount) * 0.01 END
		 FROM Accounting.[DBO].[SUBLEDGER_V6] sub 
	where AccountingTreatmentID =100254 and SUB.OtherAmount<>0 and sub.Amount =0
			  AND SUB.Period  = @Period --'2017003'
			  and L_01 = 'ELO'
			  and AccountCode in ('14003','14051')
--------------------------------------------------------------------------------------------------------------------------------------------------------------------
			---------insert CASH FX unblanace ammount 
--------------------------------------------------------------------------------------------------------------------------------------------------------------------

			INSERT INTO dbo.SubLedger_V6 (--OrigSubLedgerID,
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
											   GD9
											   )
			SELECT --99999999 AS SubLedgerID2,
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
				   0.01 * SIGN(SUM(Amount) * -1) AS otheramount,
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
--				   '03/01/2017' DateAdded,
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
				   GD9
       
			  FROM dbo.SubLedger_V6
			WHERE UPPER(SourceSystem) IN ( 'GENIUS','FIRSTGEN','Openbox','Premium') 
			--AND Frequency=@Frequency
			   AND Period        = @Period -- '2017003'
			   AND AccountingTreatmentID in (100251,100254)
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
					  GD9
			--          Frequency
			HAVING SUM(Amount) <> 0;

			---Balnace Reporting amount2

--logic to update locl and orig amount same 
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

---------insert CASH FX unblanace ammount for UDN
--------------------------------------------------------------------------------------------------------------------------------------------------------------------

			INSERT INTO dbo.SubLedger_V6 (--OrigSubLedgerID,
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
											   GD9
											   )
			SELECT --99999999 AS SubLedgerID2,
				   AccountingTreatmentID,
				   Period,
				   70301 AS AccountCode,
				   TransactionDate,
				   0.01 * SIGN(SUM(Amount) * -1) AS amount,
				   CASE
						WHEN SUM(Amount) * -1 > 0 THEN 'D'
						ELSE 'C' END AS DebitCredit,
				   'USD' ConversionCode,
				   ConversionRate,
				   0 AS otheramount,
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
--				   '03/01/2017' DateAdded,
				   CATA_LOB,
				   SourceSystem,
				   Policy_Number,
				   PaymentMethod,
				   ICPPercentage,
				   CommissionICPPercent,
				   FETICPPercent,
				   (SUM(ReportingAmount_3) * -1) AS ReportingAmount_3,
				   0 AS ReportingAmount_4,
				   GeneralDesc,
				   GD9
       
			  FROM Accounting.dbo.SubLedger_V6
			WHERE  Period        = @Period 
			   AND AccountingTreatmentID in (100251,100254)
			   AND LegalEntity IN ('UDN')  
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
					  GD9
			--          Frequency
			HAVING SUM(ReportingAmount_3) <> 0;

			---Balnace Reporting amount2



END TRY
 
BEGIN CATCH
	EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH
