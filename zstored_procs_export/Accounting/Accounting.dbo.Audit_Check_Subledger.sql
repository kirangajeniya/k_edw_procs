-- Database: Accounting
-- Schema: dbo
-- Procedure: Audit_Check_Subledger


CREATE Procedure [dbo].[Audit_Check_Subledger]
@Period varchar(7),   --'2015012'
@PeriodStDate datetime,  --'12/01/2015'
@PeriodEndDate datetime   --'01/01/2016'

AS

BEGIN

SELECT 
 'TIRS_AUR' as PolicySource,
  SUM(WP_USD) as PremiumUSD,
  SUM(WP_OC) PremiumOrig
into #TIRS_Prem
FROM EDW_PREPROD.dbo.V_AT_TIRS_Written_Premium

WHERE 
gd1 like 'TIRS%'
AND Period = @Period
AND insurercode= 'AUR'

SELECT 
 'TIRS_AUR' as PolicySource,
	 SUM(Commission_USD) CommissionUSD,
 	 SUM(Commission_OC) CommissionOrig
into #TIRS_Comm
FROM EDW_PREPROD.dbo.V_AT_TIRS_Commission
WHERE Period  = @Period
AND insurercode= 'AUR'
AND GD1 LIKE 'TIRS%'



Select
		SUM(RDU.PREMIUMUSD) PremiumUSD
		,SUM(RDU.PREMIUM) PremiumOrig
		, 'OPENBOX' PolicySource
into #OB_Prem
		From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.cognos.ATT_REV_CD ARC
				on ARC.BE_ID = RDU.REV_CD_OID
--AWW Logic Tables
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
		ON MPD.PLCY_NBR = AP.PLCY_NBR				
	Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
	Where
	
		--We are concerned from when this transaction will be Accounted. We should use Accounting Period Start Date
		MT.K2PERIOD_OF_TIME>= @PeriodStDate And MT.K2PERIOD_OF_TIME < @PeriodEndDate
And MPD.INCEPT__1 < @PeriodEndDate
		And RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
		--And plcy_nbr ='P00579A11A'
		And ARC.REV_CD_CD In ('PRM')
        And PREMIUMUSD <> 0

Select

SUM(RDU.Acquisition_Cost_USD) CommissionUSD
,SUM(RDU.AcquisitionCost) CommissionOrig
, 'OPENBOX' PolicySource
into #OB_Comm
		From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.cognos.ATT_REV_CD ARC
				on ARC.BE_ID = RDU.REV_CD_OID
--AWW Logic Tables
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
		ON MPD.PLCY_NBR = AP.PLCY_NBR				
	Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
	Where
                               MT.K2PERIOD_OF_TIME>=@PeriodStDate And MT.K2PERIOD_OF_TIME < @PeriodEndDate And
MPD.INCEPT__1 < @PeriodEndDate And
		RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
		--And plcy_nbr ='P00016S10A'
		And ARC.REV_CD_CD In ('LR12','LR15','LR22','LR23','LR28','LR16','LR17')
                               And AcquisitionCost <> 0

Select 
UPPER('OPENBOX') PolicySource
,a.PremiumUSD as PremiumUSD
,a.PremiumOrig  as PremiumOrig
,b.CommissionUSD as CommissionUSD
,b.CommissionOrig as CommissionOrig

INTO #Audit_Check_EDW	

FROM #OB_Prem a inner join #OB_Comm b ON
a.PolicySource = b.PolicySource

UNION

Select 
UPPER('TIRS_AUR') PolicySource
,a.PremiumUSD as PremiumUSD
,a.PremiumOrig  as PremiumOrig
,b.CommissionUSD as CommissionUSD
,b.CommissionOrig as CommissionOrig

FROM #TIRS_Prem a inner join #TIRS_Comm b ON
a.PolicySource = b.PolicySource

UNION

Select 
UPPER('GENIUS_AAO') PolicySource
,SUM(RDU.PREMIUMUSD*-1) as PremiumUSD
,SUM(RDU.PREMIUM*-1)  as PremiumOrig
, SUM(RDU.COMMISSIONUSD*-1) CommissionUSD
,SUM(RDU.COMMISION*-1) CommissionOrig

				
From EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU --CHECKd
			Inner Join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				on MPD.BE_ID = RDU.DIRECT_MSTR_PLCY_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRX_BRCH AB
			on	AB.BE_ID = RDU.TXN_BRCH_OID
			Left outer join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
					on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
					on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MTA
				on MTA.BE_ID = RDU.TRANSACTION_ASLOB_OID
			Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
				ON	MPD.PLCY_NBR = AP.PLCY_NBR
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_ADJ_ACC
					on MT_ADJ_ACC.BE_ID = RDU.ACCOUNTING_PERIOD_MONTH__	
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB
				on LOB.BE_ID = RDU.TRANSACTION_LOB_OID
		--AWW Logic Tables
		--Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
		--	ON MPD.PLCY_NBR = AP.PLCY_NBR				
			Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
				on BTM.BusinessTypeCode = RDU.BUSINESSTYPECODE Collate Latin1_General_CI_AI
			Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
				on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
			Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
				on LE_Map.LegalEntityCode = ATI.TRANSACTION_INSURER_CODE Collate Latin1_General_CI_AI
				And LE_Map.BranchCode = Case When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
										Else AB.TXN_BRCH_CD
										End Collate Latin1_General_CI_AI		
	Left outer join EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP icp
	on icp.insurercode =  ATI.TRANSACTION_INSURER_CODE  Collate Latin1_General_CI_AI
	and UPPER(icp.BusinessType) = UPPER(MPD.ASSMD_DIRECT_NAME) Collate Latin1_General_CI_AI
	and MPD.INCEPT__1 between icp.startdate and icp.enddate								
Where
--	RDU.PREMIUM <> 0
RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%'
AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
--User the Period rather than specific Dates.z
And LOB.END_DATE = '9999-12-31'
and AB.END_DATE='12/31/9999'
and ATI.END_DATE='12/31/9999'
And Convert(Varchar(4),Year(MT_ADJ_ACC.K1PERIOD_OF_TIME)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(MT_ADJ_ACC.K1PERIOD_OF_TIME)),2)) =   @Period -- '2015012'
--and RDU.PREMIUMUSD <>0
and Convert(Varchar(10),UPPER(LE_Map.SunGLLegalEntityCode)) in ('ASG','AHO')


UNION
Select 
'DRAGON' as SourceSystem, 
	SUM([Premium (USD)]) as PremiumUSD, 
	SUM([Premium (Original)]) PremiumOrig,
	SUM([Commission (USD)]) as CommissionUSD, 
	SUM([Commission (Original)]) as CommissionOrig 
from dbo.TBL_EP_GP earn with(nolock)
INNER JOIN	DM_DataStandard.SunGL.LegalEntityMap legal	 				-- Map Legal Entity Codes between EDW & SunGL
ON  legal.EDWLegalEntityCode = earn.TransactionInsurerCode 
--AND LegalEntityCode NOT IN ('DCS','DPR','DCI','DCT') 
LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP COM 
	on UPPER(legal.EDWLegalEntityCode) = COM.InsurerCode collate database_default
                   and earn.AssumedDirectFlag = COM.businesstype
	and earn.[Inception Date] BETWEEN COM.StartDate AND COM.EndDate 
LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP fet 
	on UPPER(legal.EDWLegalEntityCode) = fet.InsurerCode collate database_default
                   and earn.AssumedDirectFlag = fet.businesstype
	and earn.[Inception Date] BETWEEN fet.StartDate AND fet.EndDate  
where REPLACE(earn.AdjAccountPeriod, '/', '0') = @Period -- '2015012'--? 
	AND earn.policysource = 'DRAGON'
--	earn.OriginalCurrencyCode, 



select 'OPENBOX' as SourceSystem,sum(AMOUNT) PremiumUSD ,SUM(OTHERAMOUNT) PremiumOrig into #SLPremium
from subledger
where AccountCode in ('6211','62111')
and SourceSystem = 'OPENBOX'
and period = @Period -- '2015012'
UNION
select 'GENIUS_AAO' as SourceSystem,sum(AMOUNT) CommissionUSD,SUM(OTHERAMOUNT) CommissionOrig from subledger
where AccountCode in ('6211')
and SourceSystem = 'GENIUS'
and period = @Period  --'2015012'
UNION
select 'DRAGON' as SourceSystem,sum(AMOUNT) CommissionUSD,SUM(OTHERAMOUNT) CommissionUSD from subledger
where AccountCode in ('6211','62111')
and SourceSystem = 'DRAGON'
and period = @Period -- '2015012'
UNION
select 'TIRS_AUR' as SourceSystem,sum(AMOUNT) PremiumUSD ,SUM(OTHERAMOUNT) PremiumOrig 
from subledger
where AccountCode in ('6213')
and SourceSystem = 'TIRS'
and period = @Period -- '2015012'


select 'OPENBOX' as SourceSystem,sum(AMOUNT) CommissionUSD ,SUM(OTHERAMOUNT) CommissionOrig into #SLComm
from subledger
where AccountCode in('7611','76111')
and SourceSystem = 'OPENBOX'
and period = @Period  -- '2015012'
UNION
select 'GENIUS_AAO' as SourceSystem,sum(AMOUNT) CommissionUSD,SUM(OTHERAMOUNT) CommissionOrig from subledger
where AccountCode in('7611','76111')
and SourceSystem = 'GENIUS'
and period = @Period  --'2015012'
UNION
select 'DRAGON' as SourceSystem,sum(AMOUNT) CommissionUSD,SUM(OTHERAMOUNT) CommissionOrig from subledger
where AccountCode in('7611','76111')
and SourceSystem = 'DRAGON'
and period = @Period  -- '2015012'
UNION
select 'TIRS_AUR' as SourceSystem,sum(AMOUNT) CommissionUSD ,SUM(OTHERAMOUNT) CommissionOrig 
from subledger
where AccountCode in('7615')
and SourceSystem = 'TIRS'
and period = @Period  -- '2015012'


select 'SUBLEDGER', a.SourceSystem,a.PremiumUSD ,a.PremiumOrig,
b.CommissionUSD,b.CommissionOrig   
from #SLPremium a 
inner join #SLComm b on 
a.SourceSystem = b.SourceSystem
UNION
select 'EDW' ,* from #Audit_Check_EDW


END
