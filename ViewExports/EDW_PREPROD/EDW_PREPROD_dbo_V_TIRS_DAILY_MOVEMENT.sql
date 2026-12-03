

CREATE VIEW V_TIRS_DAILY_MOVEMENT
AS 

SELECT C.CONTRACT_NBR
, (
( SUM(ISNULL(summable_loss_PAID_USD,0) ) + SUM(ISNULL(summable_LAE_USD,0) ) + SUM(ISNULL(summable_CASH_LOSS_ADV_AMT_USD,0)) - SUM(ISNULL(summable_CASH_LOSS_REFUND_USD,0)))+ SUM(ISNULL(summable_OS_LOSS,0) * cr.xch_rt )+SUM(ISNULL(summable_OS_LOSS_EXP,0) * cr.xch_rt)
) AS TODAY_INCURRED
, 
(
( SUM(ISNULL(summable_loss_PAID_USD,0) ) + SUM(ISNULL(summable_LAE_USD,0) ) + SUM(ISNULL(summable_CASH_LOSS_ADV_AMT_USD,0)) - SUM(ISNULL(summable_CASH_LOSS_REFUND_USD,0)))+ SUM(ISNULL(summable_OS_LOSS,0) * cr.xch_rt)+SUM(ISNULL(summable_OS_LOSS_EXP,0) * cr.xch_rt)
)
-
 (
	( SUM(ISNULL(Daily_Movement_LOSS_PAID_USD,0) ) + SUM(ISNULL(Daily_Movement_LAE_USD,0) ) + SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0)) - SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)))+ SUM(ISNULL(Daily_Movement_OS_LOSS,0) * cr.xch_rt)+SUM(ISNULL(Daily_Movement_OS_LOSS_EXP,0) * cr.xch_rt)
 )
 AS YESTERDAY_INCURREDS
,( SUM(ISNULL(Daily_Movement_LOSS_PAID_USD,0) ) + SUM(ISNULL(Daily_Movement_LAE_USD,0) ) + SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0)) - SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)))+ SUM(ISNULL(Daily_Movement_OS_LOSS,0) * cr.xch_rt)+SUM(ISNULL(Daily_Movement_OS_LOSS_EXP,0) * cr.xch_rt) Change_In_InCurreds
,C.CLMS_PROCSS_CLM_DEPT 
, C.RPT_OFC_NM
,M.[contract_Name]
,M.CEDNG_COMPANY_NAME
,SU.full_name underwriter
,M.DIV_NAME
,M.DEPT_NAME
,M.SUB_DEPT_NAME
,M.BRKR_COMPANY_NAME
,M.EFF_DT
,M.EXP_DT
,(SELECT SUM(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD) FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U WHERE U.CONTRACT_NBR=C.CONTRACT_NBR) [AWAC_ESTIMATED_PREMIUM]

, SUM(ISNULL(summable_loss_PAID_USD,0) ) TODAY_Losses_Paid
, SUM(ISNULL(summable_LAE_USD,0) ) TODAY_Losses_Expenses_Paid
, SUM(ISNULL(SUMMABLE_OS_LOSS,0) * cr.xch_rt)  TODAY_OS_Loss 
, SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0) * cr.xch_rt) TODAY_OS_Loss_Expenses
, SUM(ISNULL(summable_CASH_LOSS_ADV_AMT_USD,0)) TODAY_Cash_Loss_Advance
, SUM(ISNULL(summable_CASH_LOSS_REFUND_USD,0)) TODAY_Cash_Loss_Refund


, SUM(ISNULL(summable_loss_PAID_USD,0) ) - SUM(ISNULL(Daily_Movement_loss_PAID_USD,0) )  YESTERDAY_Losses_Paid
, SUM(ISNULL(summable_LAE_USD,0) ) - SUM(ISNULL(Daily_Movement_LAE_USD,0) )  YESTERDAY_Losses_Expenses_Paid
, SUM(ISNULL(SUMMABLE_OS_LOSS,0) * cr.xch_rt )-  SUM(ISNULL(Daily_Movement_OS_LOSS,0) * cr.xch_rt )  YESTERDAY_OS_Loss 
, SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0) * cr.xch_rt) - SUM(ISNULL(Daily_Movement_OS_LOSS_EXP,0) * cr.xch_rt)YESTERDAY_OS_Loss_Expenses
, SUM(ISNULL(summable_CASH_LOSS_ADV_AMT_USD,0))- SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0)) YESTERDAY_Cash_Loss_Advance
, SUM(ISNULL(summable_CASH_LOSS_REFUND_USD,0))-  SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)) YESTERDAY_Cash_Loss_Refund



, SUM(ISNULL(Daily_Movement_loss_PAID_USD,0) ) Change_Losses_Paid
, SUM(ISNULL(Daily_Movement_LAE_USD,0) ) Change_Losses_Expenses_Paid
, SUM(ISNULL(Daily_Movement_OS_LOSS,0) * cr.xch_rt)  Change_OS_Loss 
, SUM(ISNULL(Daily_Movement_OS_LOSS_EXP,0) * cr.xch_rt) Change_OS_Loss_Expenses
, SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0)) Change_Cash_Loss_Advance
, SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)) Change_Cash_Loss_Refund
FROM EDW_PREPROD..RS_TIRS_CLAIMS C 
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M  ON C.CONTRACT_NBR=M.CONTRACT_NBR AND m.cntrct_SEC='$NOOID'
LEFT JOIN SRC_TIRS_DB..trty_master TM ON TM.trty_no=TRY_CAST(C.TREATY_NBR AS INT) AND TM.und_yr=C.UNDERWRITING_YEAR COLLATE DATABASE_DEFAULT
LEFT JOIN SRC_TIRS_DB..sec_users SU ON SU.employee_key=TM.und_id_current
LEFT JOIN SRC_TIRS_DB..xrf_curr_cds CR ON CR.curr_cd=C.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT AND CR.xch_rt_dt = (		SELECT P2.accounting_period_date as reg_date
	 FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1
		WHERE  GETDATE() BETWEEN  isnull(P1.accounting_period_close_date+1,'') and P2.accounting_period_close_date 
		)
WHERE C.CLMS_PROCSS_CLM_DEPT <>'Y'
GROUP BY C.CONTRACT_NBR, C.RPT_OFC_NM
,M.[contract_Name]
,M.CEDNG_COMPANY_NAME
--underwriter
,M.DIV_NAME
,M.DEPT_NAME
,M.SUB_DEPT_NAME
,M.BRKR_COMPANY_NAME
,M.EFF_DT
,M.EXP_DT
,C.CLMS_PROCSS_CLM_DEPT
,SU.full_name
HAVING abs(( SUM(ISNULL(Daily_Movement_LOSS_PAID_USD,0) ) + SUM(ISNULL(Daily_Movement_LAE_USD,0) ) + SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0)) - SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)))+ SUM(ISNULL(Daily_Movement_OS_LOSS,0) * cr.xch_rt)+SUM(ISNULL(Daily_Movement_OS_LOSS_EXP,0) * cr.xch_rt)  ) >=500000
OR ABS( SUM(ISNULL(Daily_Movement_LOSS_PAID_USD,0) ) + SUM(ISNULL(Daily_Movement_LAE_USD,0) ) + SUM(ISNULL(Daily_Movement_CASH_LOSS_ADV_AMT_USD,0))- SUM(ISNULL(Daily_Movement_CASH_LOSS_REFUND_USD,0)) ) >=500000
--ORDER BY C.CONTRACT_NBR

--SELECT * FROM  V_TIRS_DAILY_MOVEMENT
--ORDER BY CONTRACT_NBR



