-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_ACCT_TDS_Accounting


CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_ACCT_TDS_Accounting]
AS

BEGIN




/**********************************************************************************************************
* SP Name:		usp_LLYDS_TIRS_ACCT_TDS_Accounting
* Parameters:	None
* Purpose:		Populate TIRS_STG_ACCT_TDS_Accounting_LLYDS: This is the Premium (Signings table for Assumed Lloyds
* Created By:	rmotiani
* Created On:	08/31/2010
* Modified by:

*********************************************************************************************************/







SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

TRUNCATE TABLE EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting_LLYDS



--select * from EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting_LLYDS

--ALTER TABLE EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting_LLYDS
--ADD lPolicyKey INT
----PREMIUM_TYPE CHAR(1)

INSERT INTO EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting_LLYDS
(
lPolicyKey,
DOC_NBR,
INV_NBR,
CNTRCT_NBR,
ORG_CURR_CD,
STLMT_CURR_CD,
DOC_TYP_CD,
CRTD_USR_ID,
PERM_USR_ID,
LAST_MOD_USR_ID,
NET_BAL_AMT_ORIG,
NET_BAL_AMT_USD,
UNPD_AMT_ORIG,
UNPD_AMT_USD,
STLMT_BAL,
WRTN_PREM,
BRKRG,
COM_TOT,
CASH_LOSS_ADV_AMT,
CASH_LOSS_REFUND,
COMM,
DAC_ASST,
OTHR_EXPNS,
PROV_COMM,
SLDNG_SCL_COMM,
OVR_COMM,
DEFRD_COMM,
PROFIT_COMM_PAID,
NO_CLM_RBT,
MATH_RESRV,
ANUT_RESRV,
LOB_TOT,
FND_HELD_PREM,
FND_HELP_LOSS,
FND_RLSD_PREM,
FND_RLSD_LOSS,
INTR_FND_GRSS,
INTR_FND_NET,
TAX_REFUND,
TAX_NON_REFUND,
DEFRD_WTHLD,
DEFRD_RELSD,
PREM_PORT_IN,
PREM_PORT_OUT,
LOSS_PORT_IN,
LOSS_PORT_OUT,
COM_ACCT_LOSS_REFUND,
EXCH_DIFF,
ZRCH_IBNR,
ZRCH_CONTG_FND,
LAE,
LOSS_PAID,
LOSS_EXP_PAID,
OS_LOSS,
OS_LOSS_EXP,
RPRT_IBNR,
PREM_TAX,
UNERND_PREM,
REGT_DT,
ACCNT_FRM_DT,
ACCNT_TO_DT,
DUE_DT,
RECV_DT,
CRTD_DT,
PERM_DT,
LAST_MOD_DT,
BYLINE_KEY,
EARNED_PREM,
ULT_PREM,
BEG_IBNR,
END_IBNR,
WRTN_PREM_USD,
BRKRG_USD,
COM_TOT_USD,
CASH_LOSS_ADV_AMT_USD,
CASH_LOSS_REFUND_USD,
COMM_USD,
DAC_ASST_USD,
OTHR_EXPNS_USD,
PROV_COMM_USD,
SLDNG_SCL_COMM_USD,
OVR_COMM_USD,
DEFRD_COMM_USD,
PROFIT_COMM_PAID_USD,
NO_CLM_RBT_USD,
MATH_RESRV_USD,
ANUT_RESRV_USD,
LOB_TOT_USD,
FND_HELD_PREM_USD,
FND_HELP_LOSS_USD,
FND_RLSD_PREM_USD,
FND_RLSD_LOSS_USD,
INTR_FND_GRSS_USD,
INTR_FND_NET_USD,
TAX_REFUND_USD,
TAX_NON_REFUND_USD,
DEFRD_WTHLD_USD,
DEFRD_RELSD_USD,
PREM_PORT_IN_USD,
PREM_PORT_OUT_USD,
LOSS_PORT_IN_USD,
LOSS_PORT_OUT_USD,
COM_ACCT_LOSS_REFUND_USD,
EXCH_DIFF_USD,
ZRCH_IBNR_USD,
ZRCH_CONTG_FND_USD,
LAE_USD,
LOSS_PAID_USD,
LOSS_EXP_PAID_USD,
OS_LOSS_USD,
OS_LOSS_EXP_USD,
RPRT_IBNR_USD,
PREM_TAX_USD,
UNERND_PREM_USD,
ULT_PREM_USD,
BEG_IBNR_USD,
END_IBNR_USD,
EARNED_PREM_USD,
STLMT_BAL_USD,
NET_WRTN_PREM,
NET_WRTN_PREM_USD,
SIGN_LN_PCT,
ACTL_SGN_LN_PCT,
ACTL_SGN_ORDER_PCT,
SECTION_STATUS,
PREMIUM_TYPE,
REV_CD,
RISK_LOC_CNTRY

)
SELECT
lPolicyKey											= TDS.lpolicyKey,
DOC_NBR												= TDS.lPolicyLiabilityKey,
INV_NBR												= CONVERT(VARCHAR,TDS.lPolicyLiabilityDeductionKey),
CNTRCT_NBR											= C.CONTRACT_NBR,
ORG_CURR_CD											= TDS.OrigCurrencyCode,
STLMT_CURR_CD										= '-9999',
DOC_TYP_CD											= 'R',---reported
CRTD_USR_ID											= '-9999',
PERM_USR_ID											= '-9999',
LAST_MOD_USR_ID										= '-9999',
NET_BAL_AMT_ORIG									= '0',
NET_BAL_AMT_USD										= '0',
UNPD_AMT_ORIG										= '0',
UNPD_AMT_USD										= '0',
STLMT_BAL											= '0',
WRTN_PREM											= CASE WHEN TDS.RevenueCode ='PRM' THEN CONVERT(VARCHAR,TDS.TransactionAmount) ELSE '0' END,
BRKRG												= CASE WHEN TDS.RevenueCode IN ('LR7','LR8','LR10','LR14','LR19','LR26','LR37','LR42') THEN (-1)*TDS.TransactionAmount ELSE '0' END,--Brokerage,,
COM_TOT												= '0',
CASH_LOSS_ADV_AMT									= '0',
CASH_LOSS_REFUND									= '0',
COMM												= CASE WHEN TDS.RevenueCode IN ('LR12','LR15','LR16','LR17','LR22','LR23','LR28') THEN (-1)*TDS.TransactionAmount ELSE '0' END,
DAC_ASST											= '0',
OTHR_EXPNS											= CASE WHEN TDS.RevenueCode NOT IN ('PRM','LR1','LR11','LR21','LR35','LR7','LR8','LR10','LR14','LR19','LR26','LR37','LR12','LR15','LR16','LR17','LR22','LR23','LR28','LR42') THEN (-1)*TDS.TransactionAmount ELSE '0' END,
PROV_COMM											= '0',
SLDNG_SCL_COMM										= '0',--CASE WHEN TDS.RevenueCode IN ('LR4','LR5','LR6') THEN TDS.TransactionAmount ELSE '0' END,	
OVR_COMM											= '0',--CASE WHEN TDS.RevenueCode IN ('LR17','LR22','LR23') THEN TDS.RevenueCode ELSE '0' END,
DEFRD_COMM											= '0',
PROFIT_COMM_PAID									= '0',
NO_CLM_RBT											= '0',
MATH_RESRV											= '0',
ANUT_RESRV											= '0',
LOB_TOT												= '0',
FND_HELD_PREM										= '0',
FND_HELP_LOSS										= '0',
FND_RLSD_PREM										= '0',
FND_RLSD_LOSS										= '0',
INTR_FND_GRSS										= '0',
INTR_FND_NET										= '0',---Ask Tom. Can this be any of the Foreign Tax?
TAX_REFUND											= '0',
TAX_NON_REFUND										= CASE WHEN TDS.RevenueCode IN ('LR1','LR11','LR21','LR35') THEN (-1)*TDS.TransactionAmount ELSE 0 END,--Tax
DEFRD_WTHLD											= '0',
DEFRD_RELSD											= '0',
PREM_PORT_IN										= '0',
PREM_PORT_OUT										= '0',
LOSS_PORT_IN										= '0',
LOSS_PORT_OUT										= '0',
COM_ACCT_LOSS_REFUND								= '0',
EXCH_DIFF											= '0',
ZRCH_IBNR											= '0',
ZRCH_CONTG_FND										= '0',
LAE													= '0',
LOSS_PAID											= '0',
LOSS_EXP_PAID										= '0',
OS_LOSS												= '0',
OS_LOSS_EXP											= '0',
RPRT_IBNR											= '0',
PREM_TAX											= '0',
UNERND_PREM											= '0',
REGT_DT												= TDS.Time_AccountingDate,
ACCNT_FRM_DT										= TDS.Time_AccountedFromDate,
ACCNT_TO_DT											= TDS.Time_AccountedToDate,
DUE_DT												= TDS.Time_EntryDate,
RECV_DT												= TDS.Time_EntryDate,
CRTD_DT												= TDS.Time_EntryDate,
PERM_DT												= TDS.Time_EntryDate,
LAST_MOD_DT											= TDS.Time_EntryDate,
BYLINE_KEY											= 'LT' + CONVERT(VARCHAR,TDS.TDSFinancialsLloydsID),---For now
EARNED_PREM											= '0',
ULT_PREM											= '0',
BEG_IBNR											= '0',
END_IBNR											= '0',
WRTN_PREM_US										= CASE WHEN TDS.RevenueCode ='PRM' THEN CONVERT(VARCHAR,TDS.TransactionAmountUSD) ELSE '0' END,
BRKRG_USD											= CASE WHEN TDS.RevenueCode IN ('LR7','LR8','LR10','LR14','LR19','LR26','LR37','LR42') THEN CONVERT(VARCHAR,(-1)*TDS.TransactionAmountUSD) ELSE '0' END,--Brokerage,,,
COM_TOT_USD											= '0',
CASH_LOSS_ADV_AMT_USD								= '0',
CASH_LOSS_REFUND_USD								= '0',
COMM_USD											= CASE WHEN TDS.RevenueCode IN ('LR12','LR15','LR16','LR17','LR22','LR23','LR28') THEN CONVERT(VARCHAR,(-1)*TDS.TransactionAmountUSD) ELSE '0' END,
DAC_ASST_USD										= '0',
OTHR_EXPNS_USD										= CASE WHEN TDS.RevenueCode NOT IN ('PRM','LR1','LR11','LR21','LR35','LR7','LR8','LR10','LR14','LR19','LR26','LR37','LR12','LR15','LR16','LR17','LR22','LR23','LR28','LR42') THEN CONVERT(VARCHAR,(-1)*TDS.TransactionAmountUSD) ELSE '0' END,
PROV_COMM_USD										= '0',
SLDNG_SCL_COMM_USD									= '0',--CASE WHEN TDS.RevenueCode IN ('LR4','LR5','LR6') THEN CONVERT(VARCHAR,TDS.TransactionAmountUSD)ELSE '0' END,
OVR_COMM_USD										= '0',--CASE WHEN TDS.RevenueCode IN ('LR17','LR22','LR23') THEN CONVERT(VARCHAR,TDS.TransactionAmountUSD)ELSE '0' END,
DEFRD_COMM_USD										= '0',
PROFIT_COMM_PAID_USD								= '0',
NO_CLM_RBT_USD										= '0',
MATH_RESRV_USD										= '0',
ANUT_RESRV_USD										= '0',
LOB_TOT_USD											= '0',
FND_HELD_PREM_USD									= '0',
FND_HELP_LOSS_USD									= '0',
FND_RLSD_PREM_USD									= '0',
FND_RLSD_LOSS_USD									= '0',
INTR_FND_GRSS_USD									= '0',
INTR_FND_NET_USD									= '0',
TAX_REFUND_USD										= '0',
TAX_NON_REFUND_USD									= CASE WHEN TDS.RevenueCode IN ('LR1','LR11','LR21','LR35') THEN (-1)*TDS.TransactionAmountUSD ELSE 0 END,--Tax,
DEFRD_WTHLD_USD										= '0',
DEFRD_RELSD_USD										= '0',
PREM_PORT_IN_USD									= '0',
PREM_PORT_OUT_USD									= '0',
LOSS_PORT_IN_USD									= '0',
LOSS_PORT_OUT_USD									= '0',
COM_ACCT_LOSS_REFUND_USD							= '0',
EXCH_DIFF_USD										= '0',
ZRCH_IBNR_USD										= '0',
ZRCH_CONTG_FND_USD									= '0',
LAE_USD												= '0',
LOSS_PAID_USD										= '0',
LOSS_EXP_PAID_USD									= '0',
OS_LOSS_USD											= '0',
OS_LOSS_EXP_USD										= '0',
RPRT_IBNR_USD										= '0',
PREM_TAX_USD										= '0',
UNERND_PREM_USD										= '0',
ULT_PREM_USD										= '0',
BEG_IBNR_USD										= '0',
END_IBNR_USD										= '0',
EARNED_PREM_USD										= '0',
STLMT_BAL_USD										= '0',
NET_WRTN_PREM										= '0',--CASE WHEN TDS.RevenueCode ='PRM' THEN CONVERT(VARCHAR,TDS.TransactionAmountNet) ELSE '0' END,
NET_WRTN_PREM_USD									= '0',--CASE WHEN TDS.RevenueCode ='PRM' THEN CONVERT(VARCHAR,TDS.TransactionAmountNetUSD) ELSE '0' END,
SIGN_LN_PCT											= CASE isActual WHEN 0 THEN TDS.EstimatedSignLinePCT ELSE TDS.SignedLinePCT END,
ACTL_SGN_LN_PCT										= ISNULL(TDS.ActualSignLinePCT,0),
ACTL_SGN_ORDER_PCT									= ISNULL(TDS.ActualSignOrderPCT,0),
SECTION_STATUS										= TDS.SectionStatus,
PREMIUM_TYPE										= CASE isActual WHEN 1 THEN 'S' ELSE 'E' END,
REV_CD												= RevenueCode,
RISK_LOC_CNTRY										= RiskLocationCountryName
FROM
SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS  TDS
INNER JOIN EDW_Staging.dbo.TIRS_STG_CBE_Contract_LLYDS C
ON C.lPolicyKey=TDS.lPolicyKey

/***********************************
Update Prorata Flag

***********************************/

UPDATE ACCT
SET ProRataFlag=CASE CS.TRTY_TYPE_CD WHEN 'RTY' THEN '1' ELSE 0 END  
FROM EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting_LLYDS ACCT
JOIN EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS CS
ON CS.lpolicykey=ACCT.lpolicykey



---TRTY_TYPE_CD	


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END
