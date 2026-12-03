-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_Ceded_or_NonCeded_From_Subledger



CREATE PROCEDURE [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] (@vsPeriodDate 
VARCHAR(10), 
@strPoolingTypeDesc VARCHAR(10)) 
AS 
SET nocount ON 
/* 
************************************************************************************************* 
* Database Name: Accounting 
* Procedure Name: [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] 
* Description:  
* Input Parameters:  @strPoolingTypeDesc, @vsPeriodDate 
* Output Parameters: None. Returns a Data Resultset 

Execution: 
  Exec [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] '2010009','ICP_CEDED' 
  Exec [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] '2010009','ICP_NONCED' 
  Exec [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] '2010008','ICP_CEDED' 
  Exec [dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger] '2010008','ICP_NONCED' 
   
* Version History: 
* ----------------------------------------------------------------------------------------------------------- 
* Date    Name        Version      Comments 
* ----------------------------------------------------------------------------------------------------------- 
* 09/25/10  Darrin Blyden    1.00      Initial Script Development to get Subledger transactions for ICP Bermuda 
* ----------------------------------------------------------------------------------------------------------- 
* 1/13/2011 Joe Bonime		 1.10      Added column SourceSystem to sub queries
************************************************************************************************* 
*/ 
BEGIN TRY 
DECLARE @ErrorMessage  VARCHAR(2000), 
@ErrorSeverity INT, 
@ErrorState    INT 

SET @ErrorMessage = '  ' 
SET @ErrorSeverity = 0 
SET @ErrorState = 0; 

WITH cte1 AS 
				(SELECT	p.accountingtreatmentid, 
						p.accountingtreatmentidsource, 
						cont.accountcode, 
						cont.creditdebit, 
						cont.contracreditdebit, 
						cont.multiplier, 
						cont_source.accountcode AS sourceaccountcode, 
						poolingfactor1, 
						poolingfactor2, 
						poolingfactor3, 
						poolingfactor4, 
						cust.journaltype, 
						cust.journalsource, 
						cust.legalentity,
						cust.SourceSystem
				FROM	admin.accountingtreatment a 
					JOIN admin.accountingtreatmentpooling p 
						ON p.accountingtreatmentid = a.accountingtreatmentid 
					JOIN admin.accountingtreatmentcontrol cont 
						ON cont.accountingtreatmentcontrolid = p.accountingtreatmentcontrolid 
					JOIN admin.accountingtreatmentcontrol cont_source 
						ON cont_source.accountingtreatmentcontrolid = p.accountingtreatmentcontrolidsource 
					JOIN admin.accountingtreatmentcustomizations cust 
						ON cust.accountingtreatmentid = cont.accountingtreatmentid 
						WHERE	subjectarea = 'ICP' 
								AND poolingtypedesc = @strPoolingTypeDesc --'ICP_NONCED' 
				GROUP BY	p.accountingtreatmentid, 
							p.accountingtreatmentidsource, 
							cont.accountcode, 
							cont.creditdebit, 
							cont.contracreditdebit, 
							cont.multiplier, 
							cont_source.accountcode, 
							poolingfactor1, 
							poolingfactor2, 
							poolingfactor3, 
							poolingfactor4, 
							cust.journaltype, 
							cust.journalsource, 
							cust.legalentity,
							cust.SourceSystem), 
cte2 AS 
				(SELECT s.accountingtreatmentid AS accountingtreatmentidsource, 
						a.accountingtreatmentid, 
						period, 
						s.accountcode, 
						conversioncode, 
						conversionrate, 
						s.legalentity, 
						anal_t0, 
						anal_t1, 
						anal_t2, 
						anal_t3, 
						anal_t4, 
						anal_t5, 
						anal_t6, 
						anal_t7, 
						anal_t8, 
						anal_t9, 
						transactionreference, 
						DESCRIPTION, 
						subjecttopooling, 
						CASE 
							WHEN SUM(amount) > 0 THEN 'D' 
						ELSE 'C' 
						END AS debitcredit, 
						SUM(amount) AS amount, 
						SUM(otheramount) AS otheramount 
				FROM   subledger s 
				JOIN	(SELECT DISTINCT p.accountingtreatmentidsource, p.accountingtreatmentid 
						FROM	admin.accountingtreatment a 
						JOIN	admin.accountingtreatmentpooling p 
							ON p.accountingtreatmentid = a.accountingtreatmentid 
								WHERE  subjectarea = 'ICP' 
								AND poolingtypedesc = @strPoolingTypeDesc --'ICP_NONCED' 
						) a 
ON			s.accountingtreatmentid = a.accountingtreatmentidsource 
WHERE		period = @vsPeriodDate --'2010001' 
GROUP BY	s.accountingtreatmentid, 
			a.accountingtreatmentid, 
			period, 
			s.accountcode, 
			conversioncode, 
			conversionrate, 
			s.legalentity, 
			anal_t0, 
			anal_t1, 
			anal_t2, 
			anal_t3, 
			anal_t4, 
			anal_t5, 
			anal_t6, 
			anal_t7, 
			anal_t8, 
			anal_t9, 
			transactionreference, 
			DESCRIPTION, 
			subjecttopooling) 
--SELECT  c1.AccountingTreatmentID, c1.AccountingTreatmentIDSource, c1.AccountCode ,c1.CreditDebit, c1.ContraCreditDebit, c1.Multiplier, c1.ACCOUNTCODE AS SourceAccountCode, c1.POOLINGFACTOR1, c1.POOLINGFACTOR2, c1.POOLINGFACTOR3, c1.POOLINGFACTOR4 
SELECT		c1.accountingtreatmentid, 
			c1.accountingtreatmentidsource, 
			c1.accountcode, 
			c2.debitcredit, 
			c1.creditdebit, 
			c1.contracreditdebit, 
			c1.multiplier, 
			c1.accountcode AS sourceaccountcode, 
			c1.poolingfactor1, 
			c1.poolingfactor2, 
			c1.poolingfactor3, 
			c1.poolingfactor4, 
			c1.journaltype, 
			c1.journalsource, 
			period, 
			conversioncode, 
			conversionrate, 
			c2.legalentity, 
			anal_t0, 
			anal_t1, 
			anal_t2, 
			anal_t3, 
			anal_t4, 
			anal_t5, 
			anal_t6, 
			anal_t7, 
			anal_t8, 
			anal_t9, 
			transactionreference, 
			DESCRIPTION, 
			subjecttopooling, 
			CASE 
			WHEN c1.accountingtreatmentidsource = 5 
			AND CAST(Substring(c1.accountcode, 1, 1) AS INT) < 6 THEN 
			c2.amount * -1 
			ELSE c2.amount 
			END            amount, 
			CASE 
			WHEN c1.accountingtreatmentidsource = 5 
			AND CAST(Substring(c1.accountcode, 1, 1) AS INT) < 6 THEN 
			c2.otheramount * -1 
			ELSE c2.otheramount 
			END otheramount,
			c1.SourceSystem
FROM	cte1 c1
JOIN	cte2 c2 
	ON c1.accountingtreatmentidsource = c2.accountingtreatmentidsource 
		AND c1.accountingtreatmentid = c2.accountingtreatmentid 
		AND c1.sourceaccountcode = c2.accountcode 
		AND c1.legalentity = c2.legalentity 
ORDER BY	c1.accountingtreatmentid, 
			c1.accountcode, 
			c2.legalentity, 
			anal_t0, 
			anal_t1, 
			anal_t2, 
			anal_t3, 
			anal_t4, 
			anal_t5, 
			anal_t6, 
			anal_t7, 
			anal_t8, 
			anal_t9, 
			DESCRIPTION, 
			subjecttopooling 

IF @@ERROR <> 0 
BEGIN 
SET @ErrorMessage = 
'Select Failed from proc  Accounting.[dbo].[usp_Get_Ceded_or_NonCeded_From_Subledger]' 
SET @ErrorSeverity = 16 
SET @ErrorState = 1 

RAISERROR (@ErrorMessage, 
@ErrorSeverity, 
@ErrorState) 
END 
END TRY 

BEGIN CATCH 
EXEC etl.dbo.Usp_ssis_raise_error_message @ErrorMessage 
END CATCH  
