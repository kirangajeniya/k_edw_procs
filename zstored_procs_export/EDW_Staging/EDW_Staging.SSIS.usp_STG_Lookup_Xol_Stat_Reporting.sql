-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Xol_Stat_Reporting




CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Xol_Stat_Reporting]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_STG_Lookup_Xol_Stat_Reporting
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_XOL_STAT_REPORTING.sql 



*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',
@XOL_Percent NUMERIC(8,7)

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_STG_Lookup_Xol_Stat_Reporting'

--===========================================================================
-- EP and GP Join

IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'tmpXOL_PremCalcStat')
DROP TABLE EARNINGS.dbo.tmpXOL_PremCalcStat


SELECT 
	pol.plcy_nbr  PolicyNumber,
	ri.plcy_nbr  CededPolicyNumber,
	CONVERT(VARCHAR(50),pol.MSTR_PLCY_CD_2) AS PolicySectionDetailCode,
	CONVERT(VARCHAR(50),ri.MSTR_PLCY_CD_2) AS RIPolicySectionDetailCode,
	pol.incept__1 as InceptionDate,
	pol.exp__1 as ExpiryDate,
	pol.ASSMD_DIRECT_NAME as AssumedDirectFlag,
	CAST(MPI.TRANSACTION_INSURER_CODE as VARCHAR(25)) as TransactionInsurerCode,
	CAST(MPI.TRANSACTION_INSURER_NAME as VARCHAR(50)) as TransactionInsurerName,
	CAST(MPB.TXN_BRCH_CD as VARCHAR(25))  as TransactionBranchCode,
	CAST(MPB.TXN_BRCH_NAME as VARCHAR(50))  as TransactionBranchName,
	CAST(MPA.TRANSACTION_ASSURED_CODE as VARCHAR(25)) as TransactionAssuredCode,
	CAST(MPA.TRANSACTION_ASSURED_NAME as VARCHAR(50)) TransactionAssuredName,
	CAST(MPTA.TRANSACTION_ASLOB_NAME as VARCHAR(50))  as TransactionAslob,
	CAST(MPTL.TRANSACTION_LINE_OF_BUSIN as VARCHAR(25))  as TransactionLOBCode,
	CAST(MPTL.TRANSACTION_LOB_NAME as VARCHAR(50)) as TransactionLOBName,
	pol.prod_grp_cd ProductGroupCode,
	pol.prod_grp_name ProductGroupName,
	pol.prod_dept_cd ProductDepartmentCode,
	pol.prod_dept_name ProductDepartmentName,
	RI.plcy_type_cd RIPolicyTypeCode,
	ISNULL(RI.plcy_type_name,'Uncoded') RIPolicyType,
	CONVERT(VARCHAR(10),part_cd) ParticipantCode,
	CONVERT(VARCHAR(50),part_legal_nm) ParticipantLegalName,
	CONVERT(VARCHAR(50),part_st) as ParticipantState,
	CONVERT(VARCHAR(75),pol.RISK_LOC_ST_NAME) as RiskLocationState,
	CONVERT(VARCHAR(75),pol.REASSRD_NAME) as ReAssuredName,
	CONVERT(VARCHAR(50),pol.REASSRD_ST) as ReAssuredState,
	CONVERT(VARCHAR(25),ATT_PLCY.US_BUSINESS_TYPE_FLAG) as USBusinessTypeFlag,
	CONVERT(VARCHAR(75),ATT_PLCY.US_BUSINESS_TYPE) as USBusinessType,
	CONVERT(VARCHAR(25),TransactionICPFlag) as TransactionICPFlag,
	CONVERT(VARCHAR(10),TransactionICP) as TransactionICP,
	CONVERT(VARCHAR(7),REPLACE(AcctPeriodTime.Month_Code,'M','/')) AccountingPeriod,
	CONVERT(VARCHAR(7),REPLACE(AdjAcctPeriodTime.Month_Code,'M','/')) AdjAcctPeriod,
	CASE WHEN POL.PROD_GRP_CD='PRO' AND POL.INCEPT__1>'03/31/2008' THEN 1 ELSE 0 END as XOL_Flag,
	SUM(CASE
		WHEN (RI.plcy_type_name IN ('FAC Non Proportional','Fac Proportional') OR FacPol.FP='FP') THEN 0
		ELSE PREMIUMUSD
	END) as PremiumNetofFacUSD,
	SUM(CASE
		WHEN RI.plcy_type_name IN ('FAC Non Proportional','Fac Proportional') THEN 0
		ELSE CEDEDPREMIUMUSD
	END) CededPremiumNetOfFacUSD,
	SUM(PREMIUMUSD) as PremiumUSD,
	SUM(CEDEDPREMIUMUSD) as CededPremiumUSD,
	SUM(CASE
		WHEN RI.plcy_type_name IN ('FAC Non Proportional','Fac Proportional') THEN [CEDEDPREMIUMUSD]
		ELSE 0
	END)  as PremiumFacUSD,
	SUM(CASE WHEN RI.plcy_nbr in ('P_NUIC_MB_08','P_AWAC_MB_08') THEN CEDEDPREMIUMUSD ELSE 0 END) PremiumMBUSD,
	CAST(0 as NUMERIC(18,5)) PremiumNetOfMBUSD,
	CAST(0 as NUMERIC(18,5)) PremiumNetOfMBFacUSD,
	CAST(0 as NUMERIC(18,5)) PremiumNetOfMBFacXOLUSD,
	CAST(0 as NUMERIC(18,5)) CededPremiumNetOfMBFacXOLUSD,
	CAST(SUM(Ceded_Acquisition_Cost_US) AS NUMERIC(18,5)) CededAquisitionCostUSD,
	CAST(SUM(Ceded_LAE_USD) AS NUMERIC(18,5)) CededLAEUSD,
	CAST(SUM(AUTH_CLM_PD_RIUSD) AS NUMERIC(18,5)) AuthorizedCededLossALAEPaidUSD,
	CAST(SUM(CASE WHEN RI.plcy_type_name IN ('FAC Non Proportional','Fac Proportional') THEN 0
		ELSE CededNetPremiumUSD END) AS NUMERIC(18,5)) CededNetPremiumUSD,
	CAST(SUM(Ceded_Commission_USD) AS NUMERIC(18,5)) CededCommissionUSD,
	CAST(SUM(Ceded_Brokerage_USD) AS NUMERIC(18,5)) CededBrokerageUSD,
	CAST(0 AS NUMERIC(18,5)) EarnedPremiumUSD,
	CAST(0 AS NUMERIC(18,5)) EarnedPremiumNetOfMBUSD,
	CAST(0 AS NUMERIC(18,5)) EarnedPremiumNetOfMBFacUSD,
	CAST(0 AS NUMERIC(18,5)) EarnedCededPremiumUSD,
	CAST(0 AS NUMERIC(18,5)) PremiumNetICPUSD,
	CAST(0 AS NUMERIC(18,5)) NetTo3rdPartiesPostICPandXOLUSD,
	CAST(0 AS NUMERIC(18,5)) XOLRemainingAfterICP,
	CAST(0 AS NUMERIC(18,5)) TotalCededPremiumPrePooling,
	CAST(0 AS NUMERIC(18,5)) NetAfter3rdPartyICPandXOL,
	CAST(0 AS MONEY) Ceded3rdPartyPercent
INTO
	EARNINGS.dbo.tmpXOL_PremCalcStat
FROM 
	EDW_PREPROD.whsusr.rs_direct_underwriting TDS INNER JOIN
	EDW_PREPROD.dbo.map_participant mp_part ON tds.part_oid=mp_part.be_id
		and mp_part.end_date='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON TDS.direct_mstr_plcy_oid=POL.BE_ID INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_RI RI ON TDS.ceded_mstr_plcy_oid=RI.BE_ID INNER JOIN
	EDW_PREPROD.dbo.MAP_TIME AcctPeriodTime ON TDS.ACCOUNTING_PERIOD_MONTH__=AcctPeriodTime.BE_ID AND AcctPeriodTime.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_TIME AdjAcctPeriodTime ON TDS.adj_acct_period_month__oi=AdjAcctPeriodTime.BE_ID AND AdjAcctPeriodTime.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED MPA ON TDS.transaction_assured_oid=MPA.BE_ID AND MPA.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_TRX_BRCH MPB ON TDS.txn_brch_oid=MPB.BE_ID AND MPB.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER MPI ON TDS.TRANSACTION_INSURER_OID=MPI.BE_ID AND MPI.END_DATE='12/31/9999' INNER JOIN
	(SELECT MSTR_PLCY_CD,US_BUSINESS_TYPE,US_BUSINESS_TYPE_FLAG FROM  EDW_PREPROD.dbo.ATT_PLCY_EDW WHERE END_DATE = '12/31/9999' AND POLICY_SOURCE<>'DRAGON') ATT_PLCY ON POL.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD INNER JOIN
	EDW_PREPROD.dbo.MAP_TRANSACTION_LOB MPTL ON TDS.TRANSACTION_LOB_OID=MPTL.BE_ID AND MPTL.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MPTA ON TDS.TRANSACTION_ASLOB_OID=MPTA.BE_ID AND MPTA.END_DATE='12/31/9999' LEFT OUTER JOIN
	(select distinct direct_mstr_plcy_oid as BE_ID, 'FP' as FP 
	from EDW_PREPROD.whsusr.rs_direct_underwriting TDS inner join EDW_PREPROD.dbo.map_policy_ri RI ON tds.ceded_mstr_plcy_oid=ri.be_id 
	WHERE RI.plcy_type_name in ('FAC Non Proportional','Fac Proportional')) FacPol
		ON TDS.direct_mstr_plcy_oid=FacPol.BE_ID
GROUP BY
	pol.plcy_nbr,
	ri.plcy_nbr,
	pol.MSTR_PLCY_CD_2,
	ri.MSTR_PLCY_CD_2,
	pol.incept__1,
	pol.exp__1,
	pol.ASSMD_DIRECT_NAME,
	pol.prod_grp_cd,
	pol.prod_grp_name,
	pol.prod_dept_cd,
	pol.prod_dept_name,
	RI.plcy_type_cd,
	RI.plcy_type_name,
	pol.RISK_LOC_ST_NAME,
	pol.REASSRD_NAME,
	pol.REASSRD_ST,
	MPA.TRANSACTION_ASSURED_CODE,
	MPA.TRANSACTION_ASSURED_NAME,
	MPB.TXN_BRCH_CD,
	MPB.TXN_BRCH_NAME,
	MPI.TRANSACTION_INSURER_CODE,
	MPI.TRANSACTION_INSURER_NAME,
	MPTA.TRANSACTION_ASLOB_NAME,
	MPTL.TRANSACTION_LINE_OF_BUSIN,
	MPTL.TRANSACTION_LOB_NAME,
	part_cd,
	part_legal_nm,
	part_st,
	CASE WHEN POL.PROD_GRP_CD='PRO' AND POL.INCEPT__1>'03/31/2008' THEN 1 ELSE 0 END,
	US_BUSINESS_TYPE_FLAG,
	US_BUSINESS_TYPE,
	TransactionICPFlag,
	TransactionICP,
	AcctPeriodTime.Month_Code,
	AdjAcctPeriodTime.Month_Code


UPDATE 
	EARNINGS.dbo.tmpXOL_PremCalcStat
SET
	Ceded3rdPartyPercent= CedPercent
FROM
	EARNINGS.dbo.tmpXOL_PremCalcStat T1 INNER JOIN
	(SELECT PolicyNumber,
	CASE WHEN SUM(PremiumUSD)<>0 THEN SUM(CededPremiumUSD * 1.0000)/SUM(PremiumUSD * 1.0000) 
	ELSE 0 END as CedPercent FROM EARNINGS.dbo.tmpXOL_PremCalcStat 
	GROUP BY PolicyNumber) T2
	ON T1.PolicyNumber=T2.PolicyNumber


UPDATE
	EARNINGS.dbo.tmpXOL_PremCalcStat
SET
	PremiumNetICPUSD = CASE 
							WHEN TransactionICPFlag='Gross' THEN (PremiumUSD * TransactionICP)
							WHEN TransactionICPFlag='Net' AND Ceded3rdPartyPercent <>0 THEN (PremiumUSD * (1 + Ceded3rdPartyPercent) * TransactionICP)
							WHEN TransactionICPFlag='Net' AND Ceded3rdPartyPercent =0 THEN (PremiumUSD * TransactionICP)
							ELSE PremiumUSD
						END 



--DECLARE @XOL_Percent NUMERIC(8,7)
SET @XOL_Percent=(1.00000 - 0.01068)

UPDATE
	EARNINGS.dbo.tmpXOL_PremCalcStat
SET
NetTo3rdPartiesPostICPandXOLUSD=CASE 
								WHEN XOL_Flag=1 THEN -1 * Ceded3rdPartyPercent * ((premiumusd-PremiumNetICPUSD) * @XOL_Percent)
								ELSE -1 * Ceded3rdPartyPercent * (premiumusd-PremiumNetICPUSD)
								END ,
XOLRemainingAfterICP=			CASE 
								WHEN XOL_Flag=1 THEN premiumusd-PremiumNetICPUSD-((premiumusd-PremiumNetICPUSD) * @XOL_Percent)
								ELSE premiumusd-PremiumNetICPUSD-(premiumusd-PremiumNetICPUSD)
								END


UPDATE 
	EARNINGS.dbo.tmpXOL_PremCalcStat
SET
	TotalCededPremiumPrePooling=	XOLRemainingAfterICP + NetTo3rdPartiesPostICPandXOLUSD + premiumneticpusd,
	NetAfter3rdPartyICPandXOL=		premiumusd - (NetTo3rdPartiesPostICPandXOLUSD + XOLRemainingAfterICP) - premiumneticpusd




UPDATE
	EARNINGS.dbo.tmpXOL_PremCalcStat
SET
	PremiumNetOfMBUSD=PremiumUSD + PremiumMBUSD,
	PremiumNetOfMBFacUSD=PremiumUSD + PremiumMBUSD + PremiumFACUSD
FROM
	EARNINGS.dbo.tmpXOL_PremCalcStat XOL




SELECT DISTINCT MSTR_PLCY_CD_2, PLCY_TYPE_NAME,PLCY_NBR
INTO #tmpRI_FAC
FROM EDW_PREPROD.dbo.MAP_POLICY_RI RI	
WHERE PLCY_TYPE_NAME Like 'Fac%'


SELECT DISTINCT EP.PolicySectionDetailCode,'FP' as FacPol,MSTR_PLCY_CD_2 as RIPolicySectionDetailCode,
	  RI.PLCY_NBR as CededPolicyNumber,PLCY_TYPE_NAME PolTypeName 
INTO #tmRI_FAC_POL
FROM EARNINGS.dbo.TBL_EP_MONTHLY EP INNER JOIN	#tmpRI_FAC RI 
ON EP.RIPolicySectionDetailCode collate database_default=RI.MSTR_PLCY_CD_2
AND riPolicySectionDetailCode<>'Not classified at this level'


IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'TMP_EP_XOL_Stat')
DROP TABLE EARNINGS.dbo.TMP_EP_XOL_Stat


SELECT 
	PolicyNumber, EP.PolicySectionDetailCode,EP.RIPolicySectionDetailCode,
	ParticipantNameCode, TransactionASLOB, TransactionBranchCode, 
	TransactionInsurerCode,
	TransactionAssuredCode, 
	TransactionLobCode,
	TransactionICP,TransactionICPFlag,
	AccountingPeriod,CAST(NULL as VARCHAR(10)) AdjAcctPeriod,
	SUM(EarnedPremUSD) EarnedPremUSD, 
	SUM(EarnedCededPremUSD) EarnedCededPremUSD,
	CASE 
		WHEN TransactionICPFlag='Gross' THEN (SUM(EarnedPremUSD) * TransactionICP)
		WHEN TransactionICPFlag='Net' THEN ((SUM(EarnedPremUSD) + SUM(EarnedCededPremUSD)) * TransactionICP)
		ELSE SUM(EarnedPremUSD)
	END EarnedCededToBermuda,
	SUM(CASE WHEN FP.FacPol IS NULL THEN EarnedPremUSD ELSE 0 END) EarnedPremNetOfFacUSD, 
	SUM(CASE WHEN FP.FacPol IS NULL THEN EarnedCededPremUSD ELSE 0 END) EarnedCededPremNetOfFacUSD,
	SUM(CASE WHEN FP.PolTypeName in ('FAC Non Proportional','Fac Proportional') THEN (EarnedCededPremUSD) ELSE 0 END) EarnedPremFACUSD,
	SUM(CASE WHEN CededPolicyNumber in ('P_NUIC_MB_08','P_AWAC_MB_08') THEN (EarnedCededPremUSD) ELSE 0 END) EarnedPremMBUSD,
	SUM(EarnedAcquisitionCostUSD) as EarnedAcquisitionCostUSD,
	SUM(EarnedCededAcquisitionCostUSD) as EarnedCededAcquisitionCostUSD
INTO 
	EARNINGS.dbo.TMP_EP_XOL_Stat
FROM 
	EARNINGS.dbo.TBL_EP_MONTHLY EP LEFT OUTER JOIN
	#tmRI_FAC_POL FP  
	ON EP.PolicySectionDetailCode collate database_default=FP.PolicySectionDetailCode
	AND EP.RIPolicySectionDetailCode collate database_default=FP.RIPolicySectionDetailCode
GROUP BY
	PolicyNumber, EP.PolicySectionDetailCode,EP.RIPolicySectionDetailCode,
	ParticipantNameCode, TransactionASLOB, TransactionBranchCode,TransactionInsurerCode,  
	TransactionAssuredCode, TransactionLobCode,TransactionICP,TransactionICPFlag,AccountingPeriod



IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'tmpXOL_Full_Stat')
DROP TABLE EARNINGS.dbo.tmpXOL_Full_Stat


SELECT
pkXOLID	= IDENTITY(INT,1,1),
CASE WHEN EP.PolicyNumber IS NULL THEN PC.PolicyNumber ELSE EP.PolicyNumber collate database_default end AS PolicyNumber,
CASE WHEN PC.CededPolicyNumber IS NULL THEN PC.CededPolicyNumber ELSE PC.CededPolicyNumber collate database_default end AS CededPolicyNumber,
CASE WHEN EP.PolicySectionDetailCode IS NULL THEN PC.PolicySectionDetailCode ELSE EP.PolicySectionDetailCode collate database_default end AS PolicySectionDetailCode,
CASE WHEN EP.RIPolicySectionDetailCode IS NULL THEN PC.RIPolicySectionDetailCode ELSE EP.RIPolicySectionDetailCode collate database_default end AS RIPolicySectionDetailCode,
CAST (NULL AS DATETIME) AS InceptionDate,
CAST (NULL AS DATETIME) AS ExpiryDate,
CAST (NULL AS VARCHAR(50)) AS ProductGroupCode,
CAST (NULL AS VARCHAR(75)) AS ProductGroupName,
CAST (NULL AS VARCHAR(50)) AS ProductDepartmentCode,
CAST (NULL AS VARCHAR(75)) AS ProductDepartmentName,
CAST (NULL AS VARCHAR(50)) AS RIPolicyTypeCode,
CAST (NULL AS VARCHAR(25)) AS USBusinessTypeFlag,
CAST (NULL AS VARCHAR(75)) AS USBusinessType,
CAST (NULL AS VARCHAR(20)) AS AssumedDirectFlag,
CASE WHEN PC.RIPolicyType IS NULL THEN PC.RIPolicyType ELSE PC.RIPolicyType collate database_default end AS RIPolicyType,
CASE WHEN EP.TransactionInsurerCode IS NULL THEN PC.TransactionInsurerCode ELSE EP.TransactionInsurerCode collate database_default end AS TransactionInsurerCode,
CASE WHEN PC.TransactionInsurerName IS NULL THEN PC.TransactionInsurerName ELSE PC.TransactionInsurerName collate database_default end AS TransactionInsurerName,
CASE WHEN EP.TransactionBranchCode IS NULL THEN PC.TransactionBranchCode ELSE EP.TransactionBranchCode collate database_default end AS TransactionBranchCode,
TransactionBranchName,
CASE WHEN EP.TransactionAssuredCode IS NULL THEN PC.TransactionAssuredCode ELSE EP.TransactionAssuredCode collate database_default end AS TransactionAssuredCode,
CASE WHEN PC.TransactionAssuredName IS NULL THEN PC.TransactionAssuredName ELSE PC.TransactionAssuredName collate database_default end AS TransactionAssuredName,
CASE WHEN EP.TransactionAslob IS NULL THEN PC.TransactionAslob ELSE EP.TransactionAslob collate database_default end AS TransactionAslob,
CASE WHEN PC.RiskLocationState IS NULL THEN PC.RiskLocationState ELSE PC.RiskLocationState collate database_default end AS RiskLocationState,
CASE WHEN EP.ParticipantNameCode IS NULL THEN PC.ParticipantCode ELSE EP.ParticipantNameCode collate database_default end AS ParticipantCode,
ParticipantLegalName,
ParticipantState,
CASE WHEN EP.TransactionLobCode IS NULL THEN PC.TransactionLobCode ELSE EP.TransactionLobCode collate database_default end AS TransactionLobCode,
CASE WHEN PC.TransactionLobName IS NULL THEN PC.TransactionLobName ELSE PC.TransactionLobName collate database_default end AS TransactionLobName,
CASE WHEN EP.AccountingPeriod IS NULL THEN PC.AccountingPeriod ELSE EP.AccountingPeriod collate database_default end AS AccountingPeriod,
CASE WHEN EP.AdjAcctPeriod IS NULL THEN PC.AdjAcctPeriod ELSE EP.AdjAcctPeriod collate database_default end AS AdjAcctPeriod,
CASE WHEN PC.ReAssuredName IS NULL THEN PC.ReAssuredName ELSE PC.ReAssuredName collate database_default end AS ReAssuredName,
CASE WHEN PC.ReAssuredState IS NULL THEN PC.ReAssuredState ELSE PC.ReAssuredState collate database_default end AS ReAssuredState,
CASE WHEN EP.TransactionICP IS NULL THEN PC.TransactionICP ELSE EP.TransactionICP end AS TransactionICP,
CASE WHEN EP.TransactionICPFlag IS NULL THEN PC.TransactionICPFlag ELSE EP.TransactionICPFlag collate database_default end AS TransactionICPFlag,
CASE WHEN PC.PremiumUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumUSD) end AS PremiumUSD,
CASE WHEN PC.PremiumFacUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumFacUSD) end AS PremiumFacUSD,
CASE WHEN PC.PremiumMBUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumMBUSD) end AS PremiumMBUSD,
CASE WHEN PC.PremiumNetOfMBUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumNetOfMBUSD) end AS PremiumNetOfMBUSD,
CASE WHEN PC.PremiumNetOfMBFacUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumNetOfMBFacUSD) end AS PremiumNetOfMBFacUSD,
CASE WHEN PC.PremiumNetOfMBFacXOLUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumNetOfMBFacXOLUSD) end AS PremiumNetOfMBFacXOLUSD,
CASE WHEN PC.CededPremiumNetOfMBFacXOLUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededPremiumNetOfMBFacXOLUSD) end AS CededPremiumNetOfMBFacXOLUSD,
CASE WHEN PC.CededAquisitionCostUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededAquisitionCostUSD) end AS CededAquisitionCostUSD,
CASE WHEN PC.CededLAEUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededLAEUSD) end AS CededLAEUSD,
CASE WHEN PC.AuthorizedCededLossALAEPaidUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.AuthorizedCededLossALAEPaidUSD) end AS AuthorizedCededLossALAEPaidUSD,
CASE WHEN PC.CededNetPremiumUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededNetPremiumUSD) end AS CededNetPremiumUSD,
CASE WHEN PC.CededCommissionUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededCommissionUSD) end AS CededCommissionUSD,
CASE WHEN PC.CededBrokerageUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededBrokerageUSD) end AS CededBrokerageUSD,
CASE WHEN PC.CededPremiumUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededPremiumUSD) end AS CededPremiumUSD,
CASE WHEN PC.CededPremiumNetOfFacUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.CededPremiumNetOfFacUSD) end AS CededPremiumNetOfFacUSD,
CASE WHEN EP.EarnedPremUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedPremUSD) end AS EarnedPremiumUSD,
CASE WHEN EP.EarnedPremFACUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedPremFACUSD) end AS EarnedPremiumFACUSD,
CASE WHEN EP.EarnedPremNetOfFacUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedPremNetOfFACUSD) end AS EarnedPremiumNetOfFACUSD,
CASE WHEN EP.EarnedPremMBUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedPremMBUSD) end AS EarnedPremiumMBUSD,
CASE WHEN EP.EarnedCededPremUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedCededPremUSD) end AS EarnedCededPremiumUSD,
CASE WHEN EP.EarnedCededPremNetOfFacUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedCededPremNetOfFacUSD) end AS EarnedCededPremiumNetOfFacUSD,
CASE WHEN EP.EarnedAcquisitionCostUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedAcquisitionCostUSD) end AS EarnedAcquisitionCostUSD,
CASE WHEN EP.EarnedCededAcquisitionCostUSD IS NULL THEN convert(decimal(20,2),0) ELSE convert(decimal(20,2),EP.EarnedCededAcquisitionCostUSD) end AS EarnedCededAcquisitionCostUSD,
CAST(0 AS decimal(18,5)) CededAquisitionCostXOLUSD,
CAST(0 AS decimal(18,5)) CededLAEXOLUSD,
CAST(0 AS decimal(18,5)) CededNetPremiumXOLUSD,
CAST(0 AS decimal(18,5)) CededCommissionXOLUSD,
CAST(0 AS decimal(18,5)) CededBrokerageXOLUSD,
CAST(0 as decimal(18,5)) EarnedPremiumNetOfMBUSD,
CAST(0 AS decimal(18,5)) EarnedPremiumNetOfMBFacUSD,
CAST(0 AS decimal(18,5)) EarnedPremiumNetOfMBFacXOLUSD,
CAST(0 AS decimal(18,5)) EarnedCededPremiumNetOfMBFacXOLUSD,
CAST(0 AS INT) XOL_Flag,
CAST(0 AS INT) FLG_NonPropPost07,
CAST(0 AS INT) FLG_PropPreMar20_08,
CAST(0 AS INT) FLG_PropPostMar20_08,
CAST(0 AS decimal(18,5)) PremiumXOLUSD,
CAST(0 AS decimal(18,5)) CededPremiumXOLUSD,
CAST(0 AS decimal(18,5)) EarnedPremiumXOLUSD,
CAST(0 AS decimal(18,5)) EarnedCededPremiumXOLUSD,
CAST(0 AS decimal(18,5)) EarnedNetTo3rdPartiesPostICPandXOL,
CAST(0 AS decimal(18,5)) EarnedXOLRemainingAfterICP,
CAST(0 AS decimal(18,5)) EarnedTotalCededPremiumPrePooling,
CAST(0 AS decimal(18,5)) EarnedNetAfter3rdPartyICPandXOL,
CAST(0 AS decimal(18,5)) XOLAfterICP,
CAST(0 AS decimal(18,5)) [Ceded Premium after ICP and XOL],
CAST(0 AS decimal(18,5)) EarnedXOLAfterICP,
CAST(0 AS decimal(18,5)) [Earned Ceded Premium after ICP and XOL],
CASE WHEN EP.EarnedCededToBermuda is null then convert(decimal(20,2),0) else convert(decimal(20,2),EP.EarnedCededToBermuda) end AS EarnedCededToBermuda,
CASE WHEN PC.PremiumNetICPUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.PremiumNetICPUSD) end AS CededToBermuda,
CASE WHEN PC.NetTo3rdPartiesPostICPandXOLUSD is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.NetTo3rdPartiesPostICPandXOLUSD) end AS NetTo3rdPartiesPostICPandXOL,
CASE WHEN PC.XOLRemainingAfterICP is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.XOLRemainingAfterICP) end AS XOLRemainingAfterICP,
CASE WHEN PC.TotalCededPremiumPrePooling is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.TotalCededPremiumPrePooling) end AS TotalCededPremiumPrePooling,
CASE WHEN PC.NetAfter3rdPartyICPandXOL is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.NetAfter3rdPartyICPandXOL) end AS NetAfter3rdPartyICPandXOL,
CASE WHEN PC.Ceded3rdPartyPercent is null then convert(decimal(20,2),0) else convert(decimal(20,2),PC.Ceded3rdPartyPercent) end AS Ceded3rdPartyPercent,
CAST(NULL AS VARCHAR(20)) as XOLTreaty,
CAST(NULL AS INT) as AdjAcctPeriodYear
INTO EARNINGS.dbo.tmpXOL_Full_Stat
FROM
	EARNINGS.dbo.tmpXOL_PremCalcStat PC FULL OUTER JOIN
	EARNINGS.dbo.TMP_EP_XOL_Stat EP 
		ON 
		PC.PolicySectionDetailCode=EP.PolicySectionDetailCode collate database_default
		AND PC.RIPolicySectionDetailCode=EP.RIPolicySectionDetailCode collate database_default
		AND PC.PolicyNumber = EP.PolicyNumber collate database_default
		AND PC.AccountingPeriod = EP.AccountingPeriod collate database_default
		AND PC.TransactionInsurerCode=EP.TransactionInsurerCode collate database_default
		AND PC.TransactionBranchCode=EP.TransactionBranchCode collate database_default
		AND PC.TransactionAssuredCode=EP.TransactionAssuredCode collate database_default
		AND PC.TransactionAslob=EP.TransactionAslob collate database_default
		AND PC.ParticipantCode=EP.ParticipantNameCode collate database_default
		AND PC.TransactionLobCode=EP.TransactionLobCode collate database_default
		AND PC.TransactionICP=EP.TransactionICP
		AND PC.TransactionICPFlag=EP.TransactionICPFlag collate database_default


--WHERE
--	EP.PolicyNumber='U008753226/001'


UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	AdjAcctPeriod=AccountingPeriod
WHERE
	AdjAcctPeriod IS NULL
	


IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'tmpXOL_Stat')
DROP TABLE EARNINGS.dbo.tmpXOL_Stat


SELECT DISTINCT 
		PolicySectionDetailCode,RIPolicySectionDetailCode,PolicyNumber,
		CededPolicyNumber,InceptionDate,ExpiryDate,
		RIPolicyTypeCode,RIPolicyType,ProductGroupCode,ProductGroupName,
		ProductDepartmentCode,ProductDepartmentName,USBusinessTypeFlag,
		USBusinessType,AssumedDirectFlag,Ceded3rdPartyPercent,ReAssuredName, ReAssuredState,
		RiskLocationState,TransactionInsurerCode,TransactionInsurerName,
		TransactionAssuredCode,TransactionAssuredName,TransactionLOBCode,TransactionLobName,
		ParticipantCode,ParticipantLegalName, ParticipantState,TransactionBranchCode,TransactionBranchName
INTO 
	EARNINGS.dbo.tmpXOL_Stat
FROM 
	EARNINGS.dbo.tmpXOL_PremCalcStat


if NOT EXISTS (select * from EARNINGS.dbo.sysindexes where name = 'idx_TmpXOL_Stat' AND id=object_id('EARNINGS.dbo.tmpXOL_Stat'))
CREATE INDEX idx_TmpXOL_Stat ON EARNINGS.dbo.tmpXOL_Stat(PolicySectionDetailCode,RIPolicySectionDetailCode,TransactionInsurerCode,TransactionBranchCode,TransactionAssuredCode,TransactionLOBCode,ParticipantCode)

if NOT EXISTS (select * from EARNINGS.dbo.sysindexes where name = 'idx_TmpXOL2_Stat' AND id=object_id('EARNINGS.dbo.tmpXOL_Full_Stat'))
CREATE INDEX idx_TmpXOL2_Stat ON EARNINGS.dbo.tmpXOL_Full_Stat(PolicySectionDetailCode,RIPolicySectionDetailCode,TransactionInsurerCode,TransactionBranchCode,TransactionAssuredCode,TransactionLOBCode,ParticipantCode)


UPDATE 
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	InceptionDate=P.InceptionDate,
	ExpiryDate=P.ExpiryDate,
	ProductGroupCode=P.ProductGroupCode,
	ProductGroupName=P.ProductGroupName,
	ProductDepartmentCode=P.ProductDepartmentCode,
	ProductDepartmentName=P.ProductDepartmentName,
	RIPolicyTypeCode=P.RIPolicyTypeCode,
	RIPolicyType=P.RIPolicyType,
	ParticipantLegalName=P.ParticipantLegalName,
	ParticipantState=P.ParticipantState,
	TransactionBranchName=P.TransactionBranchName,
	TransactionInsurerName=P.TransactionInsurerName,
	USBusinessType=P.USBusinessType,
	USBusinessTypeFlag=P.USBusinessTypeFlag,
	AssumedDirectFlag=P.AssumedDirectFlag,
	Ceded3rdPartyPercent=P.Ceded3rdPartyPercent,
	ReAssuredName=P.ReAssuredName,
	ReAssuredState=P.ReAssuredState,
	TransactionLobName=P.TransactionLobName,
	RiskLocationState=P.RiskLocationState,
	CededPolicyNumber=P.CededPolicyNumber,
	AdjAcctPeriodYear=CAST(LEFT(AdjAcctPeriod,4) AS INT)
FROM
	EARNINGS.dbo.tmpXOL_Full_Stat X INNER JOIN
	EARNINGS.dbo.tmpXOL_Stat P ON X.PolicySectionDetailCode collate database_default=P.PolicySectionDetailCode AND
	X.RIPolicySectionDetailCode collate database_default=P.RIPolicySectionDetailCode AND
	X.TransactionLOBCode collate database_default=P.TransactionLOBCode AND
	X.TransactionBranchCode collate database_default=P.TransactionBranchCode AND
	X.TransactionInsurerCode collate database_default=P.TransactionInsurerCode AND
	X.TransactionAssuredCode collate database_default=P.TransactionAssuredCode AND
	X.ParticipantCode collate database_default=P.ParticipantCode
---OPTION (MAXDOP 1)


UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	XOL_Flag=1,
	XOLTreaty='XP_BDA_A_08'
WHERE
	ProductGroupCode='PRO' AND InceptionDate>'03/31/2008'


UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	FLG_NonPropPost07=CASE WHEN ProductGroupCode<>'PRO' AND InceptionDate>'12/31/2006' THEN 1 ELSE 0 END,
	FLG_PropPreMar20_08=CASE WHEN ProductGroupCode='PRO' AND InceptionDate<='03/20/2008' THEN 1 ELSE 0 END,
	FLG_PropPostMar20_08=CASE WHEN ProductGroupCode='PRO' AND InceptionDate>'03/20/2008' THEN 1 ELSE 0 END


UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	EarnedPremiumNetOfMBUSD=EarnedPremiumUSD + EarnedPremiumMBUSD,
	EarnedPremiumNetOfMBFacUSD=EarnedPremiumNetOfFacUSD + EarnedPremiumMBUSD + EarnedPremiumFACUSD


---DECLARE @XOL_Percent NUMERIC(8,7)
SET @XOL_Percent=(1.00000 - 0.01068)

UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	PremiumNetOfMBFacXOLUSD=CASE WHEN XOL_Flag=1 THEN PremiumNetOfMBFacUSD * @XOL_Percent ELSE PremiumNetOfMBFacUSD END,
	CededPremiumNetOfMBFacXOLUSD=CASE WHEN XOL_Flag=1 THEN CededPremiumNetOfFacUSD * @XOL_Percent ELSE CededPremiumNetOfFacUSD END,
	CededAquisitionCostXOLUSD=CASE WHEN XOL_Flag=1 THEN CededAquisitionCostUSD  * @XOL_Percent ELSE CededAquisitionCostUSD END,
	CededLAEXOLUSD=CASE WHEN XOL_Flag=1 THEN CededLAEUSD * @XOL_Percent ELSE CededLAEUSD END,
	CededNetPremiumXOLUSD=CASE WHEN XOL_Flag=1 THEN CededNetPremiumUSD * @XOL_Percent ELSE CededNetPremiumUSD END,
	CededCommissionXOLUSD=CASE WHEN XOL_Flag=1 THEN CededCommissionUSD * @XOL_Percent ELSE CededCommissionUSD END,
	CededBrokerageXOLUSD=CASE WHEN XOL_Flag=1 THEN CededBrokerageUSD * @XOL_Percent ELSE CededBrokerageUSD END,
	EarnedPremiumNetOfMBFacXOLUSD=CASE WHEN XOL_Flag=1 THEN EarnedPremiumNetOfMBFacUSD * @XOL_Percent ELSE EarnedPremiumNetOfMBFacUSD END,
	EarnedCededPremiumNetOfMBFacXOLUSD=CASE WHEN XOL_Flag=1 THEN EarnedCededPremiumNetOfFacUSD * @XOL_Percent ELSE EarnedCededPremiumNetOfFacUSD END


UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	PremiumXOLUSD=PremiumNetOfMBFacXOLUSD-PremiumNetOfMBFacUSD,
	CededPremiumXOLUSD=CededPremiumNetOfMBFacXOLUSD -CededPremiumNetOfFacUSD,
	EarnedPremiumXOLUSD=EarnedPremiumNetOfMBFacXOLUSD-EarnedPremiumNetOfMBFacUSD ,
	EarnedCededPremiumXOLUSD=EarnedCededPremiumNetOfMBFacXOLUSD-EarnedCededPremiumNetOfFacUSD



--Here 
---DECLARE @XOL_Percent NUMERIC(8,7)
SET @XOL_Percent=(1.00000 - 0.01068)

UPDATE
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
EarnedNetTo3rdPartiesPostICPandXOL=CASE 
								WHEN XOL_Flag=1 THEN -1 * Ceded3rdPartyPercent * ((Earnedpremiumusd-EarnedCededToBermuda) * @XOL_Percent)
								ELSE -1 * Ceded3rdPartyPercent * (EarnedPremiumUSD-EarnedCededToBermuda)
								END ,
EarnedXOLRemainingAfterICP=			CASE 
								WHEN XOL_Flag=1 THEN EarnedPremiumUSD-EarnedCededToBermuda-((Earnedpremiumusd-EarnedCededToBermuda) * @XOL_Percent)
								ELSE Earnedpremiumusd-EarnedCededToBermuda-(Earnedpremiumusd-EarnedCededToBermuda)
								END


UPDATE 
	EARNINGS.dbo.tmpXOL_Full_Stat
SET
	EarnedTotalCededPremiumPrePooling=	EarnedXOLRemainingAfterICP + EarnedNetTo3rdPartiesPostICPandXOL + EarnedCededToBermuda,
	EarnedNetAfter3rdPartyICPandXOL=	EarnedPremiumUSD - (EarnedNetTo3rdPartiesPostICPandXOL + EarnedXOLRemainingAfterICP) - EarnedCededToBermuda





-- Here

IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'LOOKUP_XOL_MEASURES_STAT')
drop table EARNINGS.DBO.LOOKUP_XOL_MEASURES_STAT

EXEC EARNINGS.dbo.sp_rename 'EARNINGS.dbo.tmpXOL_Full_Stat', 'LOOKUP_XOL_MEASURES_STAT'


IF EXISTS (SELECT * FROM EARNINGS.dbo.sysobjects WHERE [name] = 'tmpXOL_Fix_Stat')
DROP TABLE EARNINGS.dbo.tmpXOL_Fix_Stat


SELECT
	LOOKUP_XOL_MEASURES_STAT.pkXOLID,
	LOOKUP_XOL_MEASURES_STAT.PolicyNumber
INTO 
	EARNINGS.dbo.tmpXOL_Fix_Stat
FROM         
	earnings.dbo.LOOKUP_XOL_MEASURES_STAT LOOKUP_XOL_MEASURES_STAT  INNER JOIN
      earnings.dbo.LOOKUP_XOL_MEASURES_STAT LOOKUP_XOL_MEASURES_1 ON 
      LOOKUP_XOL_MEASURES_STAT.PolicyNumber = LOOKUP_XOL_MEASURES_1.PolicyNumber AND 
      LOOKUP_XOL_MEASURES_STAT.CededPolicyNumber = LOOKUP_XOL_MEASURES_1.CededPolicyNumber AND 
      LOOKUP_XOL_MEASURES_STAT.RIPolicyTypeCode = LOOKUP_XOL_MEASURES_1.RIPolicyTypeCode AND  
      LOOKUP_XOL_MEASURES_STAT.TransactionInsurerCode = LOOKUP_XOL_MEASURES_1.TransactionInsurerCode AND 
      LOOKUP_XOL_MEASURES_STAT.TransactionBranchName = LOOKUP_XOL_MEASURES_1.TransactionBranchName AND 
      LOOKUP_XOL_MEASURES_STAT.TransactionAssuredCode = LOOKUP_XOL_MEASURES_1.TransactionAssuredCode AND 
      LOOKUP_XOL_MEASURES_STAT.TransactionAssuredName = LOOKUP_XOL_MEASURES_1.TransactionAssuredName AND 
      LOOKUP_XOL_MEASURES_STAT.TransactionAslob = LOOKUP_XOL_MEASURES_1.TransactionAslob AND 
      LOOKUP_XOL_MEASURES_STAT.ParticipantCode = LOOKUP_XOL_MEASURES_1.ParticipantCode AND 
      LOOKUP_XOL_MEASURES_STAT.ParticipantLegalName = LOOKUP_XOL_MEASURES_1.ParticipantLegalName AND
      LOOKUP_XOL_MEASURES_STAT.AccountingPeriod = LOOKUP_XOL_MEASURES_1.AccountingPeriod
WHERE
--LOOKUP_XOL_MEASURES.policynumber='U006294303/001' AND 
LOOKUP_XOL_MEASURES_STAT.adjacctperiod<>LOOKUP_XOL_MEASURES_1.adjacctperiod
AND (LOOKUP_XOL_MEASURES_STAT.EarnedPremiumUSD<>0 OR LOOKUP_XOL_MEASURES_STAT.EarnedCededPremiumUSD<>0)
AND LOOKUP_XOL_MEASURES_STAT.adjacctperiod<>LOOKUP_XOL_MEASURES_1.accountingperiod


DELETE
	EARNINGS.dbo.tmpXOL_Fix_STAT
WHERE
	PolicyNumber IN (
	select policynumber from earnings.dbo.LOOKUP_XOL_MEASURES_STAT group by policynumber 
	having (abs(sum(premiumusd) - sum(earnedpremiumusd))<100) and (abs(sum(cededpremiumusd) - sum(earnedcededpremiumusd))<100)
	)


UPDATE
	EARNINGS.dbo.LOOKUP_XOL_MEASURES_STAT
SET
	EarnedPremiumUSD=0,
	EarnedPremiumFACUSD=0,
	EarnedPremiumNetOfFACUSD=0,
	EarnedPremiumMBUSD=0,
	EarnedCededPremiumUSD=0,
	EarnedCededPremiumNetOfFacUSD=0,
	EarnedPremiumNetOfMBUSD=0,
	EarnedPremiumNetOfMBFacUSD=0,
	EarnedPremiumNetOfMBFacXOLUSD=0,
	EarnedCededPremiumNetOfMBFacXOLUSD=0,
	EarnedCededToBermuda=0,
	EarnedNetTo3rdPartiesPostICPandXOL=0,
	EarnedXOLRemainingAfterICP=0,
	EarnedTotalCededPremiumPrePooling=0,
	EarnedNetAfter3rdPartyICPandXOL=0,
	EarnedCededPremiumXOLUSD=0
FROM
	EARNINGS.dbo.LOOKUP_XOL_MEASURES_STAT XOL INNER JOIN
	EARNINGS.dbo.tmpXOL_Fix_STAT FIX ON XOL.pkXOLID=FIX.pkXOLID


UPDATE
	EARNINGS.dbo.LOOKUP_XOL_MEASURES_STAT
SET
	EarnedPremiumNetOfMBUSD=EarnedPremiumUSD + EarnedPremiumMBUSD,
	EarnedPremiumNetOfMBFacUSD=EarnedPremiumNetOfFacUSD + EarnedPremiumMBUSD + EarnedPremiumFACUSD,
	XOLAfterICP=(PremiumXOLUSD * TransactionICP) + CededPremiumXOLUSD,
	[Ceded Premium after ICP and XOL]=CASE WHEN TransactionICPFlag='Net' THEN CededPremiumUSD ELSE
			(CededPremiumXOLUSD + CededPremiumUSD) * (1-TransactionICP) END,
	EarnedXOLAfterICP=(EarnedPremiumXOLUSD * TransactionICP) + EarnedCededPremiumXOLUSD,
	[Earned Ceded Premium after ICP and XOL]=CASE WHEN TransactionICPFlag='Net' THEN EarnedCededPremiumUSD ELSE
			(EarnedCededPremiumXOLUSD + EarnedCededPremiumUSD) * (1-TransactionICP) END






--select sum(premiumusd) from tmpXOL_PremCalcStat
--select sum(earnedpremusd) from TMP_EP_XOL_Stat
--select sum(premiumusd) , sum(earnedpremiumusd) from tmpXOL_Full_Stat


/*
select policynumber,sum(premiumusd) Premium,sum(earnedpremiumusd) EarnPremium  FROM
	EARNINGS.dbo.LOOKUP_XOL_MEASURES_STAT XOL
group by policynumber
having abs(sum(premiumusd) - sum(earnedpremiumusd)) >10
order by policynumber
*/


EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_STG_Lookup_Xol_Stat_Reporting' 








END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END














