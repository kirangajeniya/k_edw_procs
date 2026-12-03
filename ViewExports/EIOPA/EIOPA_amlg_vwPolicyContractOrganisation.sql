
CREATE VIEW [amlg].[vwPolicyContractOrganisation]
AS

SELECT	src.[src_Code],
		ISNULL(bt.[BusinessTypeKey], -1) [BusinessTypeKey],
		ISNULL(ins.[InsurerKey], 0) [InsurerKey],
		ISNULL(br.[BranchKey], -1) [BranchKey],
		ISNULL(isb.[BranchKey], -1) [IssuingBranchKey],
		ISNULL(afb.[BranchKey], -1) [AffiliateBranchKey],
		ISNULL(lob.[EdwLineOfBusinessKey], -1) [EdwLineOfBusinessKey],
		ISNULL(lob.[LineOfBusinessKey], -1) [LineOfBusinessKey],
		ISNULL(RTRIM(src.[MasterAffiliateFlag]),'') [MasterAffiliateFlag],
		ISNULL(RTRIM(src.[BranchCode]),'') [BranchCode],
		ISNULL(RTRIM(src.[AffiliateBranchCode]),'') [AffiliateBranchCode],
		ISNULL(RTRIM(src.[ProductGroup]),'') [ProductGroup],
		ISNULL(RTRIM(src.[Department]),'') [Department],
		ISNULL(RTRIM(src.[PropertyCasualtyFlag]),'') [PropertyCasualtyFlag], --[T9Code]
		ISNULL(RTRIM(src.[ActuarialLOB]),'') [ActuarialLOB],
		ISNULL(RTRIM(src.[AwwFlag]),'') [AwwFlag],
		ISNULL(RTRIM(src.[AffiliateDepartmentCode]),'') [AffiliateDepartmentCode],
		ISNULL(RTRIM(src.[USBusinessTypeFlag]),'') [USBusinessTypeFlag],
		ISNULL(RTRIM(src.[MasterRegion]),'') [MasterRegion],
		ISNULL(RTRIM(src.[AffiliateRegion]),'') [AffiliateRegion],
		ISNULL(RTRIM(src.[PolicyLineOfBusiness]),'') [PolicyLineOfBusiness],
		ISNULL(RTRIM(src.[PolicyLineOfBusinessCode]),'') [PolicyLineOfBusinessCode],
		ISNULL(RTRIM(CONVERT(VARCHAR(255), llo.[class] COLLATE DATABASE_DEFAULT)), '') [LloydsClassOfBusinessCode],
		ISNULL(RTRIM(CONVERT(VARCHAR(255), llo.[cob] COLLATE DATABASE_DEFAULT)), '') [LloydsClassOfBusiness],
		CONVERT(VARCHAR(36), HASHBYTES('SHA1',
				CONVERT(VARCHAR(255), ISNULL(bt.[BusinessTypeKey], -1)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(ins.[InsurerKey], 0)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(br.[BranchKey], -1)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(isb.[BranchKey], -1)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(afb.[BranchKey], -1)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(lob.[EdwLineOfBusinessKey], -1)) + '|' +
				CONVERT(VARCHAR(255), ISNULL(lob.[LineOfBusinessKey], -1)) + '|' +
				ISNULL(RTRIM(src.[MasterAffiliateFlag]),'') + '|' +
				ISNULL(RTRIM(src.[BranchCode]),'') + '|' +
				ISNULL(RTRIM(src.[AffiliateBranchCode]),'') + '|' +
				ISNULL(RTRIM(src.[ProductGroup]),'') + '|' +
				ISNULL(RTRIM(src.[Department]),'') + '|' +
				ISNULL(RTRIM(src.[PropertyCasualtyFlag]),'') + '|' + --[T9Code]
				ISNULL(RTRIM(src.[ActuarialLOB]),'') + '|' +
				ISNULL(RTRIM(src.[AwwFlag]),'') + '|' +
				ISNULL(RTRIM(src.[AffiliateDepartmentCode]),'') + '|' +
				ISNULL(RTRIM(src.[USBusinessTypeFlag]),'') + '|' +
				ISNULL(RTRIM(src.[MasterRegion]),'') + '|' +
				ISNULL(RTRIM(src.[AffiliateRegion]),'') + '|' +
				ISNULL(RTRIM(src.[PolicyLineOfBusiness]),'') + '|' +
				ISNULL(RTRIM(src.[PolicyLineOfBusinessCode]),'') + '|' +
				ISNULL(RTRIM(CONVERT(VARCHAR(255), llo.[class])), '') + '|' +
				ISNULL(RTRIM(CONVERT(VARCHAR(255), llo.[cob])), '')
				)) [HashValue]--Note that the HashValue excludes src_Code and is intended to be used in dimOrganisation
FROM 
(
	SELECT 
		mp.[BE_ID] COLLATE DATABASE_DEFAULT [src_Code],
		mp.[PLCY_NBR] COLLATE DATABASE_DEFAULT [PolicyNumber],
		CONVERT(VARCHAR(255), mp.ASSMD_DIRECT_NAME ) COLLATE DATABASE_DEFAULT [BusinessType],
		CONVERT(VARCHAR(255), mp.INSRD_CD) COLLATE DATABASE_DEFAULT [InsurerCode],
		CONVERT(VARCHAR(255), mp.BRANCH_NAME ) COLLATE DATABASE_DEFAULT [Branch],
		CONVERT(VARCHAR(255), RTRIM(CASE WHEN maf.[Code] IS NULL THEN mp.BRANCH_NAME ELSE ISNULL(apae.AFFILIATE_BRANCH_NAME, mp.BRANCH_NAME) END) COLLATE DATABASE_DEFAULT) [IssuingBranch],
		CONVERT(VARCHAR(255), apae.AFFILIATE_BRANCH_NAME) COLLATE DATABASE_DEFAULT [AffiliateBranch],
		--CONVERT(VARCHAR(255), mp.LOB ) COLLATE DATABASE_DEFAULT [EdwLineOfBusinessCode],
		CONVERT(VARCHAR(255), CASE
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('RET') THEN 'RET'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
	--                            WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('INT') THEN 'INT'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'TRSM' THEN 'TRSM'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND mp.PLCY_LOB_CD = 'FGP' THEN 'FGP'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE = 'DRAGON' THEN 'GEN'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
								WHEN mp.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
								ELSE	RTRIM(mp.PLCY_PROD_DEPT_CD)
								END) COLLATE DATABASE_DEFAULT [EdwLineOfBusinessCode],
		CONVERT(VARCHAR(255), ISNULL(ap.MasterAffiliateFlag, 'X') COLLATE DATABASE_DEFAULT) [MasterAffiliateFlag], --[T2Code]
		CONVERT(VARCHAR(255), mp.BRANCH_CD ) COLLATE DATABASE_DEFAULT [BranchCode],
		CONVERT(VARCHAR(255), apae.AFFILIATE_BRANCH_CD) COLLATE DATABASE_DEFAULT [AffiliateBranchCode],
		CONVERT(VARCHAR(255), mp.PLCY_PROD_GRP_NAME ) COLLATE DATABASE_DEFAULT [ProductGroup],
		CONVERT(VARCHAR(255), mp.PLCY_PROD_DEPT_NAME ) COLLATE DATABASE_DEFAULT [Department],
		CONVERT(VARCHAR(255), CASE WHEN mp.PROD_GRP_NAME = 'Property' THEN 'P' ELSE 'C' END)  [PropertyCasualtyFlag], --[T9Code]
		CONVERT(VARCHAR(255), ISNULL(ap.ACTUARIAL_LOB, '') COLLATE DATABASE_DEFAULT) ActuarialLOB,
		CONVERT(VARCHAR(255), ISNULL(ap.AwwFlag, '') COLLATE DATABASE_DEFAULT) AwwFlag,
		CONVERT(VARCHAR(255), ISNULL(apae.[AFFILIATE_DEPT_CD], '') COLLATE DATABASE_DEFAULT) AffiliateDepartmentCode,
		CONVERT(VARCHAR(255), CASE WHEN (ap.US_BUSINESS_TYPE_FLAG='-9999') THEN 'I' ELSE ISNULL(ap.US_BUSINESS_TYPE_FLAG,'X') END COLLATE DATABASE_DEFAULT) USBusinessTypeFlag,
		CONVERT(VARCHAR(255),	CASE 
								WHEN mp.BRCH_GRP_NAME ='USA' 
								THEN 'USA' 
								WHEN mp.BRCH_GRP_NAME='Bermuda' AND mp.PLCY_PROD_DEPT_CD <>'C9' 
								THEN 'USA'  
								ELSE 'INT' 
								END  COLLATE DATABASE_DEFAULT) MasterRegion,
		CONVERT(VARCHAR(255),	CASE 
								WHEN apae.AFFILIATE_BRANCH_GROUP_NAME='USA' 
								THEN 'USA' 
								WHEN apae.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND apae.AFFILIATE_DEPT_CD<>'C9' 
								THEN 'USA' 
								WHEN ISNULL(apae.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') 
								THEN 'INT'  
								ELSE '-9999' 
								END  COLLATE DATABASE_DEFAULT) AffiliateRegion,
		CONVERT(VARCHAR(255), mp.PLCY_LOB_NAME ) COLLATE DATABASE_DEFAULT [PolicyLineOfBusiness],
		CONVERT(VARCHAR(255), mp.PLCY_LOB_CD ) COLLATE DATABASE_DEFAULT [PolicyLineOfBusinessCode]
	FROM [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp
	LEFT JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ap ON ap.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
	LEFT JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_AFFILIATE_EDW] apae ON mp.PLCY_NBR = apae.PLCY_NBR
	LEFT JOIN [MDS].[mdm].[Lists] maf ON maf.[Code] COLLATE DATABASE_DEFAULT = ap.MasterAffiliateFlag AND maf.[Name] = 'Master Affiliate Flag'
	
	UNION ALL

	SELECT 
		mc.BE_ID COLLATE DATABASE_DEFAULT [src_Code],
		ISNULL(mc.[CONTRACT_REFERENCE], mc.[CONTRACT_NBR]) COLLATE DATABASE_DEFAULT [PolicyNumber],
		CONVERT(VARCHAR(255), 'Assumed' ) [BusinessType],
		CONVERT(VARCHAR(255), mc.[InsurerCode]) COLLATE DATABASE_DEFAULT [InsurerCode],
		CONVERT(VARCHAR(255), mc.RPT_OFF_NAME ) COLLATE DATABASE_DEFAULT [Branch],
		CONVERT(VARCHAR(255), mc.RPT_OFF_NAME)  COLLATE DATABASE_DEFAULT [IssuingBranch],
		CONVERT(VARCHAR(255), '' ) [AffiliateBranch],
		--CONVERT(VARCHAR(255), mc.SUB_DEPT_CD ) COLLATE DATABASE_DEFAULT [EdwLineOfBusinessCode],
		CONVERT(VARCHAR(255), RTRIM(mc.financial_lob)) COLLATE DATABASE_DEFAULT [EdwLineOfBusinessCode],
		CONVERT(VARCHAR(255), '') [MasterAffiliateFlag], --[T2Code]
		CONVERT(VARCHAR(255), mc.[SunBranchCode] ) COLLATE DATABASE_DEFAULT [BranchCode],
		CONVERT(VARCHAR(255), '' ) [AffiliateBranchCode],
		CONVERT(VARCHAR(255), '' ) COLLATE DATABASE_DEFAULT [ProductGroup],
		CONVERT(VARCHAR(255), mc.DEPT_NAME) COLLATE DATABASE_DEFAULT [Department],
		CONVERT(VARCHAR(255), RTRIM(mc.T9_Code)) COLLATE DATABASE_DEFAULT [PropertyCasualtyFlag], --[T9Code]
		CONVERT(VARCHAR(255), ISNULL(ActuarialLOB, '')) COLLATE DATABASE_DEFAULT ActuarialLOB,
		CONVERT(VARCHAR(255), '') AwwFlag,
		CONVERT(VARCHAR(255), '') AffiliateDepartmentCode,
		CONVERT(VARCHAR(255), '') USBusinessTypeFlag,
		CONVERT(VARCHAR(255), '') MasterRegion,
		CONVERT(VARCHAR(255), '') AffiliateRegion,
		CONVERT(VARCHAR(255), '') [PolicyLineOfBusiness],
		CONVERT(VARCHAR(255), '') [PolicyLineOfBusinessCode]
	FROM	[EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc
) src 
LEFT JOIN	[amlg].[dimBusinessType] bt ON bt.[BusinessType] = src.[BusinessType]
LEFT JOIN	[amlg].[dimInsurer] ins ON ins.[InsurerCode] = src.[InsurerCode] AND ins.[IsCurrent] = 1
LEFT JOIN	[amlg].[dimBranch] br ON br.[Branch] = src.[Branch] AND br.[IsCurrent] = 1
LEFT JOIN	[amlg].[dimBranch] afb ON afb.[Branch] = src.[AffiliateBranch] AND afb.[IsCurrent] = 1
LEFT JOIN	[amlg].[dimBranch] isb ON isb.[Branch] = src.[IssuingBranch] AND isb.[IsCurrent] = 1
LEFT JOIN	[amlg].[dimEdwLineOfBusiness] lob ON lob.[EdwLineOfBusinessCode] = src.[EdwLineOfBusinessCode] AND lob.[IsCurrent] = 1
LEFT JOIN	
	(
		SELECT	[PolicyNumber], 
				[COB], 
				[Class], 
				ROW_NUMBER() OVER (PARTITION BY [PolicyNumber] ORDER BY [Written_Premium_USD_Reporting] DESC, [PolicyExposureUSD_Reporting] DESC, [COB], [OriginalCurrencyCode]) rn
		FROM	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] llo 
	) llo ON llo.[PolicyNumber] = src.[PolicyNumber] AND llo.rn = 1

