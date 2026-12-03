

CREATE VIEW LOOKUP_BINDER
AS 

SELECT 
policynumber, 
case 
when rtrim(policytype)='DECLARATION - DEC SIGNING'  THEN 'Declaration - Dec Signing'
when rtrim(policytype)='DECLARATION - MASTER EARNING'   THEN 'Declaration - Master Earning'
when rtrim(policytype)='DECLARATION - MASTER SIGNING'  THEN 'Declaration - Master Signing'
when rtrim(policytype)='MASTER' THEN 'Master'                     
when rtrim(policytype)='MASTER - FULL BINDER' THEN 'Master - Full Binder'         
when rtrim(policytype)='MASTER - LINESLIP' THEN 'Master - Lineslip'         
when rtrim(policytype)='MASTER - PRIOR SUBMIT' THEN 'Master - Prior Submit'   
when rtrim(policytype)='MASTER - RATED BINDER' THEN 'Master - Rated Binder'
else rtrim(policytype) end policytype,
masterpolicy,yoa,max(rtrim(bordereaufrequency)) bordereaufrequency,masterepi,'GENIUS' AS Source,EPI_CCY,
CAST(ISNULL(pol.PLCY_STAT_NAME,'Uncoded') AS VARCHAR(100)) AS PolicyStatus, GPI as MasterGPI
,last_modified_date
FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS Main
	LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol 
		ON Main.masterpolicy = pol.PLCY_NBR 
		AND pol.MSTR_PLCY_1 = '$NOOID' 
		AND pol.MSTR_PLCY_2 = '$NOOID' 
		AND pol.MSTR_PLCY_3 = '$NOOID'
    group by
    policynumber, 
case 
when rtrim(policytype)='DECLARATION - DEC SIGNING'  THEN 'Declaration - Dec Signing'
when rtrim(policytype)='DECLARATION - MASTER EARNING'   THEN 'Declaration - Master Earning'
when rtrim(policytype)='DECLARATION - MASTER SIGNING'  THEN 'Declaration - Master Signing'
when rtrim(policytype)='MASTER' THEN 'Master'                     
when rtrim(policytype)='MASTER - FULL BINDER' THEN 'Master - Full Binder'         
when rtrim(policytype)='MASTER - LINESLIP' THEN 'Master - Lineslip'         
when rtrim(policytype)='MASTER - PRIOR SUBMIT' THEN 'Master - Prior Submit'   
when rtrim(policytype)='MASTER - RATED BINDER' THEN 'Master - Rated Binder'
else rtrim(policytype) end,
masterpolicy,yoa,masterepi
,EPI_CCY,
CAST(ISNULL(pol.PLCY_STAT_NAME,'Uncoded') AS VARCHAR(100)), GPI
, last_modified_date
UNION ALL
SELECT 
PolicyNumber	
,CASE 
WHEN PolicyType	= 'MASTER' THEN 'Master'
WHEN PolicyType	= 'DECLARATION - MASTER EARNING' THEN 'Declaration - Master Earning'
WHEN PolicyType	= 'DECLARATION - DEC SIGNING' THEN 'Declaration - Dec Signing'
WHEN PolicyType	= 'DECLARATION - MASTER SIGNING' THEN 'Declaration - Master Signing'
WHEN PolicyType	= 'MASTER - CONSORTIUM' THEN 'Master - Consortium'
WHEN PolicyType	= 'MASTER - FULL BINDER' THEN 'Master - Full Binder'
WHEN PolicyType	= 'MASTER - GROUP POLICY' THEN 'Master - Group Policy'
WHEN PolicyType	= 'MASTER - LINESLIP' THEN 'Master - Lineslip'
WHEN PolicyType	= 'MASTER - PRIOR SUBMIT' THEN 'Master - Prior Submit'
WHEN PolicyType	= 'MASTER - RATED BINDER' THEN 'Master - Rated Binder'
ELSE PolicyType
END PolicyType,
MasterPolicy,	
YOA	,
CASE
WHEN BordereauFrequency	 = 'MONTHLY' THEN 'Monthly'
WHEN BordereauFrequency	 = 'QUARTERLY' THEN 'Quarterly'
WHEN BordereauFrequency	 = 'ANNUALLY' THEN 'Annual'
ELSE BordereauFrequency	 
end BordereauFrequency	,
MasterEPI
,'OPENBOX' AS Source, EPI_CCY,
CAST(ISNULL(pol.PLCY_STAT_NAME,'Uncoded') AS VARCHAR(100)) AS PolicyStatus
,MasterGPI
,last_modified_date
FROM EDW_PREPROD.dbo.LOOKUP_BINDER_OB  MainOB
	LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol 
		ON MainOB.masterpolicy = pol.PLCY_NBR 
		AND pol.MSTR_PLCY_1 = '$NOOID' 
		AND pol.MSTR_PLCY_2 = '$NOOID' 
		AND pol.MSTR_PLCY_3 = '$NOOID'

UNION ALL
SELECT DISTINCT
PolicyNumber	
,CASE 
WHEN PolicyType	= 'MASTER' THEN 'Master'
WHEN PolicyType	= 'DECLARATION - MASTER EARNING' THEN 'Declaration - Master Earning'
WHEN PolicyType	= 'DECLARATION - DEC SIGNING' THEN 'Declaration - Dec Signing'
WHEN PolicyType	= 'DECLARATION - MASTER SIGNING' THEN 'Declaration - Master Signing'
WHEN PolicyType	= 'MASTER - CONSORTIUM' THEN 'Master - Consortium'
WHEN PolicyType	= 'MASTER - FULL BINDER' THEN 'Master - Full Binder'
WHEN PolicyType	= 'MASTER - GROUP POLICY' THEN 'Master - Group Policy'
WHEN PolicyType	= 'MASTER - LINESLIP' THEN 'Master - Lineslip'
WHEN PolicyType	= 'MASTER - PRIOR SUBMIT' THEN 'Master - Prior Submit'
WHEN PolicyType	= 'MASTER - RATED BINDER' THEN 'Master - Rated Binder'
ELSE PolicyType
END PolicyType,
MasterPolicy,	
YOA	,
CASE
WHEN BordereauFrequency	 = 'MONTHLY' THEN 'Monthly'
WHEN BordereauFrequency	 = 'QUARTERLY' THEN 'Quarterly'
WHEN BordereauFrequency	 = 'ANNUALLY' THEN 'Annual'
ELSE BordereauFrequency	 
end BordereauFrequency	,
MasterEPI
,'WEBSURE' AS Source, EPI_CCY,
CAST(ISNULL(pol.PLCY_STAT_NAME,'Uncoded') AS VARCHAR(100)) AS PolicyStatus
,0.00 AS MasterGPI
,last_modified_date
FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE  MainOB
	LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol 
		ON MainOB.masterpolicy = pol.PLCY_NBR 
		AND ISNULL(pol.MSTR_PLCY_CD_1, '1') = '1'
		AND ISNULL(pol.MSTR_PLCY_CD_2, '1') = '1'
    AND ISNULL(pol.MSTR_PLCY_CD_3, '1') = '1'

