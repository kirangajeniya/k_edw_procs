
/**************************************************************************************************************************************
**
**		Name:	 EDW_PREPROD.dbo.[vw_LOOKUP_ACTUARIAL_RATE_MONITOR_EDW]
**		Desc:	This view reads Bermuda Genius policy data from EDW
**				This view supports the end point for the Rate Monitoring Nexa App
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		2026-02-20	 Maxwell Hill		Initial version.  
**
***************************************************************************************************************************************/
CREATE   VIEW [dbo].[vw_LOOKUP_ACTUARIAL_RATE_MONITOR_EDW]
AS

WITH cteSection
AS (
	SELECT 
		mpd.[PLCY_SECT_DET],
		mpd.[PLCY_NBR] AS [POLICYNUMBER],	
		CASE
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'General Casualty' THEN 'Bermuda GC'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Property' THEN 'Bermuda Property'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Healthcare PL' THEN 'Bermuda HC'	
		WHEN mpd.[PLCY_PROD_DEPT_NAME] IN ('Errors and Omissions', 'Professional Lines', 'Cyber')
		THEN 
			CASE WHEN lpaa.[Assured_NAIC] IN  ('541199', '541191', '541120', '541110')
			THEN 'Lawyers'
			ELSE mstr.[LOB_NAME] /*pdlob.[LOB]*/ --LOB = LOB from EDW Genius Rate Change Pull
			END
		ELSE mstr.[LOB_NAME] /*pdlob.[LOB]*/  
		END AS [LOB],
		CASE
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'General Casualty' THEN 'Bermuda GC'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Property' 
		THEN 
			CASE mstr.[LOB_NAME]
			WHEN 'General Property' THEN 'Bermuda General Property'
			ELSE 'Bermuda Energy'
			END	
		WHEN mpd.[PLCY_PROD_DEPT_NAME] = 'Healthcare PL' THEN 'Bermuda HC'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] IN ('Errors and Omissions', 'Professional Lines', 'Cyber') THEN 'Bermuda PL'
		ELSE ape.[DR_GOALGROUP] 
		END AS [GOAL_GROUP],
		mpd.[ASSRD_CD] AS [ACCID],
		mpd.[ASSRD_ST] AS [ACCSTATE],
		CASE
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'General Casualty' THEN 'Bermuda GC'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Property' 
		THEN 
			CASE mstr.[LOB_NAME]
			WHEN 'General Property' THEN 'Bermuda General Property'
			ELSE 'Bermuda Energy'
			END
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Healthcare PL' THEN 'Bermuda HC'
		WHEN mpd.[PLCY_PROD_DEPT_NAME] IN ('Errors and Omissions', 'Professional Lines', 'Cyber') THEN ape.[POLICY_SUBPRODUCT] --REN_PRODUCT = Sub Product from EDW Genius Rate Change Pull
		ELSE mpd.[PLCY_PROD_DEPT_NAME] 
		END AS [PRODUCT],
		CASE 
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'Property' 
			THEN 
				CASE mstr.[LOB_NAME]
				WHEN 'General Property' THEN 'Bermuda General Property'
				ELSE 'Bermuda Energy'
				END
		WHEN mpd.[PLCY_PROD_DEPT_NAME] =  'General Casualty' 
			THEN CONCAT (
					'Bermuda GC',
					' - ',
					'ex Wildfire',
					' - ',
					mpd.[PLCY_COV_TYPE_NAME]
					)
		WHEN mpd.[PLCY_PROD_DEPT_NAME] = 'Healthcare PL' 
			THEN 'Bermuda HC' + 
				CASE
				WHEN ISNULL(MIN(apsde.[OCC_ATTACH] * apsde.[OCC_EXCH_RT]), 0.0) <= 1000000
				THEN ' - Lead'
				ELSE ' - Excess'
				END
		WHEN mpd.[PLCY_PROD_DEPT_NAME] IN ('Errors and Omissions', 'Professional Lines')
			THEN CONCAT(
					mpd.[PLCY_PROD_DEPT_NAME],
					' - ',
					ape.[POLICY_SUBPRODUCT],
					' - ',
					CASE WHEN lpaa.[Assured_NAIC] IN  ('541199', '541191', '541120', '541110')
					THEN 'Lawyers'
					ELSE mstr.[LOB_NAME] 
					END
					)
		WHEN mpd.[PLCY_PROD_DEPT_NAME] = 'Cyber'
			THEN CONCAT(
					mpd.[PLCY_PROD_DEPT_NAME],
					' - ',
					CASE WHEN lpaa.[Assured_NAIC] IN  ('541199', '541191', '541120', '541110')
					THEN 'Lawyers'
					ELSE mstr.[LOB_NAME] 
					END
					)
		ELSE mpd.[PLCY_PROD_DEPT_NAME]
		END AS [Product_Expanded],
		CONVERT(VARCHAR(50), NULL/*rsdu.[COVERAGE]*/) AS [Cov],
		ISNULL(ape.[DR_PLCY_NBR], ape.[PLCY_NBR]/*RTRIM(rsdu.[TRANS_REF1])*/) AS [SUBPOLICYNO],
		RTRIM(mpd.[ASSRD_NAME]) AS [ACCNAME],
		mpd.[ASSRD_NFP_FLG] AS [ACCNFP],
		ape.[DR_TYPEOFORG] /*expo.S1VALUE*/ AS [TYPE_OF_ORG],
		ape.[DR_PUBLICFLAG] AS [SUBPUBLIC],
		'' AS [DOReporting Group],
		ape.[SUBTREATYALLOC] AS [TREATY],
		ape.[DR_SUBMISSIONID] AS [SUBID],
		CONVERT(DATE, mpd.[INCEPT__1]) AS [EFFDATE],
		CONVERT(DATE, mpd.[EXP__1]) AS [EXPDATE],
		CONVERT(NUMERIC(19, 14), CONVERT(NUMERIC(19, 12), DATEDIFF(DAY, mpd.[INCEPT__1], mpd.[EXP__1])) / 365.0) AS [TERM],
		CONVERT(NUMERIC(19, 4), mpd.[COMM_P_1])/100 AS [COMM],
		mpd.[RENEW_BUS_CD] AS [SUBRENEWALINDICATOR],
		SUM(rsdu.[PREMIUMUSD]) AS [sect_PREM],
		(CONVERT(NUMERIC(19, 4), apsde.[OCC_LIMIT] * apsde.[OCC_EXCH_RT])) AS [sect_LIMIT],
		mpd.[PLCY_COV_TYPE_NAME] AS [Text1],
		(CONVERT(NUMERIC(19, 4), CASE
			WHEN CONVERT(NUMERIC(19, 4), ape.[SUBLIMIT2]) > 0
				THEN ape.[SUBLIMIT2]
			ELSE ape.[SUBLIMIT4]
			END)) AS [AGGLIMIT],
		(CONVERT(NUMERIC(19, 4), ape.[SUBDED1])) AS [DED],
		(CONVERT(NUMERIC(19, 4), ISNULL(apsde.[OCC_ATTACH] * apsde.[OCC_EXCH_RT], 0.0))) AS [sect_ATTACH],
		ape.[DR] AS [PEIND],
		CONVERT(DATE, ape.[DR_SUBRETRODATE]) AS [RETRO],
		mstr.[LOB_NAME] /*pdlob.[LOB]*/ AS [AWLOB],
		mpd.[PLCY_STAT_NAME] AS [STATUS],
		mpd.[PLCY_ADMITTED_FLAG] AS [ADMITTED],
		1 AS [OTHER_FACTOR],
		/*expo.EXPSIZE*/'' AS [EXPSIZE],
		/*expo.EXPSIZEDESC*/'' AS [EXPSIZEDESC],
		/*expo.EXPAFACTOR*/'' AS [A_FACTOR],
		/*expo.EXPNAME1*/'' AS [EXPNAME1],
		ISNULL(CONVERT(NUMERIC(19, 4), ape.[PLCY_EXPOSURE_USD]), 0) AS [EXP],
		/*expo.EXPNAME2*/'' AS [EXPNAME2],
		/*IIF(CAST(expo.EXPVALUE2 NUMERIC(19, 4)) > 0, CAST(expo.EXPVALUE2 NUMERIC(19, 4)), 0)*/ 0 AS [EXP2],
		/*expo.EXPNAME3*/'' AS [EXPNAME3],
		/*IIF(CAST(expo.EXPVALUE3 NUMERIC(19, 4)) > 0, CAST(expo.EXPVALUE3 NUMERIC(19, 4)), 0)*/0 AS [EXP3],
		CONVERT(NUMERIC(19, 8), 0.0) AS [ILF],
		CONVERT(NUMERIC(19, 8), 0.0) AS [DED_FACTOR],
		CONVERT(NUMERIC(19, 8), 0.0) AS [EXP_ILF],
		CONVERT(NUMERIC(19, 8), 0.0) AS [EXP_DED_FACTOR],
		DATEPART(Year, mpd.[INCEPT__1]) AS [Year],
		DATEPART(Quarter, mpd.[INCEPT__1]) AS [Quarter],
		DATEPART(Month, mpd.[INCEPT__1]) AS [Month],
		CONVERT(VARCHAR(100), '') AS [Notes],
		CONVERT(VARCHAR(100), '') AS [Updated],
		CONVERT(DATE, mpd.[INCEPT__1]) AS [subeffdate2],
		mpd.[BRANCH_NAME] AS [BRANCHDESC],
		mpd.[POLICY_SOURCE] AS [Source],
		CONVERT(VARCHAR(10), DATENAME(MONTH, mpd.[INCEPT__1])) AS [Report Month],
		CONVERT(BIT, CASE 
				WHEN RIGHT(ape.[DR_SUBPROGRAM], 6) = 'Excess' AND LEFT(mpd.[PROD_NAME], 4) = 'Casu'
					THEN 1
				ELSE 0
				END) AS [XS and Not RPG?],
		CONVERT(VARCHAR(100), RTRIM(ISNULL(ape.[DR_PLCY_NBR], ape.[PLCY_NBR]/*RTRIM(rsdu.[TRANS_REF1])*/))) AS [Concat ID],
		mpd.[BOUND_DT] AS [SUBBOUNDDATE],
		CONVERT(NUMERIC(19,4), apsde.[DR_AUTO_PRIMARY_LIMIT]) [DR_AUTO_PRIMARY_LIMIT],
		CONVERT(NUMERIC(19,4), apsde.[DR_PRODUCT_PRIMARY_LIMIT]) [DR_PRODUCT_PRIMARY_LIMIT],
		CONVERT(NUMERIC(19,4), apsde.[DR_PREMOPS_PRIMARY_LIMIT]) [DR_PREMOPS_PRIMARY_LIMIT],
		/*(
			SELECT MAX(v)
			FROM (
				VALUES (ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_AUTO_PRIMARY_LIMIT]), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_PRODUCT_PRIMARY_LIMIT]), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_PREMOPS_PRIMARY_LIMIT]), 0))
				) AS value(v)
			) AS [Minimum_UL_Attachment],
		NULL AS [Layer_Bot],
		(
			(
				SUM(CASE ISNULL(CONVERT(NUMERIC(19, 4), apsde.[OCC_PART_OF]), 0)
					WHEN 0
						THEN ISNULL(CONVERT(NUMERIC(19, 4), apsde.[OCC_LIMIT]), 0)
					ELSE ISNULL(CONVERT(NUMERIC(19, 4), apsde.[OCC_PART_OF]), 0)
					END * apsde.[OCC_EXCH_RT]) 
					+ ISNULL(MIN(apsde.[OCC_ATTACH] * apsde.[OCC_EXCH_RT]), 0)
				) 
			) + (
			SELECT MAX(v)
			FROM (
				VALUES (ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_AUTO_PRIMARY_LIMIT]), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_PRODUCT_PRIMARY_LIMIT]), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), apsde.[DR_PREMOPS_PRIMARY_LIMIT]), 0))
				) AS value(v)
			) AS [Layer_Top],
		*/AVG(apsde.[OCC_EXCH_RT]) [OCC_EXCH_RT],
		(CONVERT(NUMERIC(19, 4), ISNULL(apsde.[OCC_ATTACH] * apsde.[OCC_EXCH_RT], 0.0))) AS [sect_OCC_ATTACH],
		(CONVERT(NUMERIC(19, 4), apsde.[OCC_PART_OF]) * apsde.[OCC_EXCH_RT]) AS [sect_OCC_PART_OF],
		(CONVERT(NUMERIC(19, 4), apsde.[OCC_LIMIT] * apsde.[OCC_EXCH_RT])) AS [sect_OCC_LIMIT],
		mpd.[UW_FIRST_NM] AS [UW_FirstName],
		mpd.[UW_LAST_NM] AS [UW_LastName],
		mpd.[BRANCH_CD] AS [TRXBRANCHBUCODE],
		mpd.[BRKR_CONT_COMP_NM] AS [PRODUCER],
		abe.[drbrokertype],
		mpd.[BRKRGRP_NAME],
		mpd.[RENEW_BUS_NAME],
		ape.[PLCY_RENEW_OF],
		(SELECT MAX(UpdateDate)
        FROM (VALUES (MAX(mpd.[modify_datetime])), (MAX(rsdu.[transaction_date])), (MAX(mstr.[modify_datetime])), (MAX(apsde.[START_DATE])), (MAX(ape.[LAST_UPDT_DT]))) AS AllUpdateDates(UpdateDate)) AS [UpdateDate]
	FROM [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mpd 
	JOIN [EDW_PREPROD].[WHSUSR].[RS_Direct_Underwriting] AS rsdu ON mpd.BE_ID = rsdu.[DIRECT_MSTR_PLCY_OID]
	JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_SECT_DET_EDW] apsde ON mpd.PLCY_SECT_DET = apsde.[BE_ID]
	JOIN [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mstr ON mstr.[BE_ID] = mpd.[MSTR_PLCY_1]
	JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ape ON ape.[MSTR_PLCY_CD] = mpd.[MSTR_PLCY_CD]
	JOIN [EDW_PREPROD].[dbo].[MAP_TRANSACTION_TYPE_EDW] mtx ON mtx.[BE_ID] = rsdu.[TXN_TYPE_OID]
--	LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_TYPEOFSUBCLASS LLTOC ON LLTOC.PLCY_NBR = mpd.PLCY_NBR
--	LEFT OUTER JOIN [EDW_PREPROD].[dbo].[VW_BRANCH] [BRANCH_POLICY] ON [BRANCH_POLICY].[TXN_BRCH_CD] = mpd.[BRANCH_CD]
	LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_POLICY_ASSURED_ADDRESS] lpaa ON lpaa.[Assured_Code] = mpd.[ASSRD_CD]
	--LEFT OUTER JOIN [EDW_PREPROD].[dbo].[VW_PRODUCT_DEPT_LOB] pdlob ON pdlob.[Product Group Code] = mpd.[PLCY_PROD_GRP_CD] AND pdlob.[Product Department Code] = mpd.[PLCY_PROD_DEPT_CD] AND pdlob.[LOB Code] = mpd.[PLCY_LOB_CD]
	LEFT OUTER JOIN [EDW_PREPROD].[dbo].[att_brkr] abe ON abe.be_id=mpd.[BRKR] AND abe.[end_date] = '9999-12-31 00:00:00.000'

	WHERE 1=1--mpd.[PLCY_STAT_NAME] IN ('Policy Bound', 'Canceled')
	AND	LTRIM(RTRIM(mtx.[TXN_TYPE_NAME])) = 'Premium'
	AND ISNULL(rsdu.[PREMIUMUSD], 0) <> 0
	AND mpd.[policy_source] = 'GENIUS'
	AND mpd.[BRCH_GRP_NAME] = 'Bermuda'
	AND mpd.[PLCY_STAT_NAME] IN ('Booked','Renewed','Cancelled','Expired')
	AND mpd.[BOUND_DT] > '2023-01-01'

	GROUP BY 
		mpd.[PLCY_SECT_DET],
		--mpd.[PLCY_SECT_CD],
	--	ape.[DR_SUBPROGRAM],
		mpd.[PLCY_NBR],	
		ape.[POLICY_SUBPRODUCT],
		mpd.[ASSRD_CD],
		mpd.[ASSRD_ST],
		mpd.[PROD_NAME],
		mpd.[BRCH_GRP_NAME],
		mpd.[PLCY_PROD_DEPT_NAME],
		mstr.[LOB_NAME],
		ape.[DR_GOALGROUP],
		lpaa.[Assured_NAIC],
		--CONVERT(VARCHAR(50), rsdu.[COVERAGE]),
		ISNULL(ape.[DR_PLCY_NBR], ape.[PLCY_NBR]/*RTRIM(rsdu.[TRANS_REF1])*/),
		RTRIM(mpd.[ASSRD_NAME]),
		mpd.[ASSRD_NFP_FLG],
		ape.[DR_TYPEOFORG],
		ape.[DR_PUBLICFLAG],
		ape.[SUBTREATYALLOC],
		ape.[DR_SUBMISSIONID],
		mpd.[INCEPT__1],
		mpd.[EXP__1],
		mpd.[COMM_P_1],
		mpd.[RENEW_BUS_CD],
/*		CONVERT(NUMERIC(19, 4), CASE
			WHEN CONVERT(NUMERIC(19, 4), ape.[SUBLIMIT1]) > 0
				THEN ape.[SUBLIMIT1]
			ELSE ape.[SUBLIMIT3]
			END),
*/		mpd.[PLCY_COV_TYPE_NAME],
/*		CONVERT(NUMERIC(19, 4), CASE 
			WHEN CONVERT(NUMERIC(19, 4), ape.[SUBLIMIT2]) > 0
				THEN ape.[SUBLIMIT2]
			ELSE ape.[SUBLIMIT4]
			END),
		CONVERT(NUMERIC(19, 4), ape.[SUBDED1]),*/
		--apsde.[OCC_EXCH_RT],
		ape.[DR],
		ape.[DR_SUBRETRODATE],
		mstr.[LOB_NAME],
		mpd.[PLCY_STAT_NAME],
		mpd.[PLCY_ADMITTED_FLAG],
		ape.[PLCY_EXPOSURE_USD],
		mpd.[INCEPT__1],
		mpd.[BRANCH_NAME],
		mpd.[POLICY_SOURCE],
		CONVERT(BIT, CASE 
				WHEN RIGHT(ape.[DR_SUBPROGRAM], 6) = 'Excess' AND LEFT(mpd.[PROD_NAME], 4) = 'Casu'
					THEN 1
				ELSE 0
				END),
		CONVERT(VARCHAR(100), ISNULL(ape.[DR_PLCY_NBR], ape.[PLCY_NBR]/*RTRIM(rsdu.[TRANS_REF1])*/)  + '-' + CONVERT(VARCHAR(6), DATEDIFF(day, mpd.[INCEPT__1], '1899-12-31'))),
		mpd.[BOUND_DT],
		apsde.[DR_AUTO_PRIMARY_LIMIT],
		apsde.[DR_PRODUCT_PRIMARY_LIMIT],
		apsde.[DR_PREMOPS_PRIMARY_LIMIT],
		mpd.[UW_FIRST_NM],
		mpd.[UW_LAST_NM],
		mpd.[BRANCH_CD],
		mpd.[BRKR_CONT_COMP_NM],
		abe.[drbrokertype],
		mpd.[BRKRGRP_NAME],
		mpd.[RENEW_BUS_NAME],
		ape.[PLCY_RENEW_OF],
		CONVERT(NUMERIC(19, 4), apsde.[OCC_LIMIT] * apsde.[OCC_EXCH_RT]),
		(CONVERT(NUMERIC(19, 4), ISNULL(apsde.[OCC_ATTACH] * apsde.[OCC_EXCH_RT], 0.0))),		
		(CONVERT(NUMERIC(19, 4), apsde.[OCC_PART_OF]) * apsde.[OCC_EXCH_RT]),
		(CONVERT(NUMERIC(19, 4), apsde.[OCC_LIMIT] * apsde.[OCC_EXCH_RT])),
		(CONVERT(NUMERIC(19, 4), CASE
			WHEN CONVERT(NUMERIC(19, 4), ape.[SUBLIMIT2]) > 0
				THEN ape.[SUBLIMIT2]
			ELSE ape.[SUBLIMIT4]
			END)),
		(CONVERT(NUMERIC(19, 4), ape.[SUBDED1]))

	--HAVING ISNULL(SUM(rsdu.[PREMIUMUSD]), 0) <> 0	
	)
	,ctePolicy AS (
		SELECT
			[POLICYNUMBER],
			[LOB],
			[GOAL_GROUP],
			[ACCID],
			[ACCSTATE],
			[PRODUCT],
			[Product_Expanded],
			[Cov],
			[SUBPOLICYNO],
			[ACCNAME],
			[ACCNFP],
			[TYPE_OF_ORG],
			[SUBPUBLIC],
			[DOReporting Group],
			[TREATY],
			[SUBID],
			[EFFDATE],
			[EXPDATE],
			[TERM],
			[COMM],
			[SUBRENEWALINDICATOR],
			[Text1],
			[AGGLIMIT],
			[DED],
			[PEIND],
			[RETRO],
			[AWLOB],
			[STATUS],
			[ADMITTED],
			[OTHER_FACTOR],
			[EXPSIZE],
			[EXPSIZEDESC],
			[A_FACTOR],
			[EXPNAME1],
			[EXP],
			[EXPNAME2],
			[EXP2],
			[EXPNAME3],
			[EXP3],
			[ILF],
			[DED_FACTOR],
			[EXP_ILF],
			[EXP_DED_FACTOR],
			[Year],
			[Quarter],
			[Month],
			[Notes],
			[Updated],
			[subeffdate2],
			[BRANCHDESC],
			[Source],
			[Report Month],
			[XS and Not RPG?],
			[Concat ID],
			[SUBBOUNDDATE],
			[DR_AUTO_PRIMARY_LIMIT],
			[DR_PRODUCT_PRIMARY_LIMIT],
			[DR_PREMOPS_PRIMARY_LIMIT],
			[OCC_EXCH_RT],
			[UW_FirstName],
			[UW_LastName],
			[TRXBRANCHBUCODE],
			[PRODUCER],
			[drbrokertype],
			[BRKRGRP_NAME],
			[RENEW_BUS_NAME],
			[PLCY_RENEW_OF],
			MAX([UpdateDate]) AS [UpdateDate],
			SUM([sect_PREM]) AS [PREM],
			MAX([sect_LIMIT]) AS [LIMIT],
			MIN([sect_ATTACH]) AS [ATTACH],
			MIN([sect_OCC_ATTACH]) AS [OCC_ATTACH],
			MAX([sect_OCC_PART_OF]) AS [OCC_PART_OF],
			MAX([sect_OCC_LIMIT]) AS [OCC_LIMIT]

		FROM cteSection
		GROUP BY 
			[POLICYNUMBER],
			[LOB],
			[GOAL_GROUP],
			[ACCID],
			[ACCSTATE],
			[PRODUCT],
			[Product_Expanded],
			[Cov],
			[SUBPOLICYNO],
			[ACCNAME],
			[ACCNFP],
			[TYPE_OF_ORG],
			[SUBPUBLIC],
			[DOReporting Group],
			[TREATY],
			[SUBID],
			[EFFDATE],
			[EXPDATE],
			[TERM],
			[COMM],
			[SUBRENEWALINDICATOR],
			[Text1],
			[AGGLIMIT],
			[DED],
			[PEIND],
			[RETRO],
			[AWLOB],
			[STATUS],
			[ADMITTED],
			[OTHER_FACTOR],
			[EXPSIZE],
			[EXPSIZEDESC],
			[A_FACTOR],
			[EXPNAME1],
			[EXP],
			[EXPNAME2],
			[EXP2],
			[EXPNAME3],
			[EXP3],
			[ILF],
			[DED_FACTOR],
			[EXP_ILF],
			[EXP_DED_FACTOR],
			[Year],
			[Quarter],
			[Month],
			[Notes],
			[Updated],
			[subeffdate2],
			[BRANCHDESC],
			[Source],
			[Report Month],
			[XS and Not RPG?],
			[Concat ID],
			[SUBBOUNDDATE],
			[DR_AUTO_PRIMARY_LIMIT],
			[DR_PRODUCT_PRIMARY_LIMIT],
			[DR_PREMOPS_PRIMARY_LIMIT],
			[OCC_EXCH_RT],
			[UW_FirstName],
			[UW_LastName],
			[TRXBRANCHBUCODE],
			[PRODUCER],
			[drbrokertype],
			[BRKRGRP_NAME],
			[RENEW_BUS_NAME],
			[PLCY_RENEW_OF]
	)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SELECT renp.[RENEW_BUS_NAME] AS [BusinessType],
	renp.[POLICYNUMBER],
	'' AS [EXCLUDED_REPORTING],
	'' AS [PREMIUM_BELOW_MIN_PREM],
	'' AS [EXCLUDED_REPORTING_APPROVAL],
	'Yes' AS [RATE_CHANGE_EXCLUDED],
	renp.[LOB],
	renp.[GOAL_GROUP],
	renp.[ACCID],
	renp.[ACCSTATE],
	renp.[PRODUCT] AS [REN_PRODUCT],
	renp.[PRODUCT_EXPANDED] AS [REN_PRODUCT_EXPANDED],
	expp.[PRODUCT] AS [EXP_PRODUCT],
	expp.[PRODUCT_EXPANDED] AS [EXP_PRODUCT_EXPANDED],
	renp.[Cov],
	renp.[SUBPOLICYNO] AS [SUBPOLICYNO],
	renp.[ACCNAME] AS [ACCNAME],
	renp.[ACCNFP] AS [ACCNFP],
	renp.[TYPE_OF_ORG],
	renp.[SUBPUBLIC] AS [SUBPUBLIC],
	renp.[DOReporting Group],
	renp.[TREATY],
	renp.[SUBID] AS [REN_SUBID],
	expp.[SUBID] AS [EXP_SUBID],
	renp.[EFFDATE] AS [REN_EFFDATE],
	renp.[EXPDATE] AS [REN_EXPDATE],
	expp.[EFFDATE] AS [EXP_EFFDATE],
	expp.[EXPDATE] AS [EXP_EXPDATE],
	renp.[TERM] AS [REN_TERM],
	renp.[COMM] AS [REN_COMM],
	expp.[TERM] AS [EXP_TERM],
	renp.[SUBRENEWALINDICATOR] AS [REN_SUBRENEWALINDICATOR],
	expp.[SUBRENEWALINDICATOR] AS [EXP_SUBRENEWALINDICATOR],
	renp.[PREM] AS [REN_PREM],
	renp.[LIMIT] AS [REN_LIMIT],
	renp.[Text1] AS [REN_Text1],
	expp.[Text1] AS [EXP_Text1],
	renp.[AGGLIMIT] AS [REN_AGGLIMIT],
	renp.[DED] AS [REN_DED],
	renp.[ATTACH] AS [REN_ATTACH],
	renp.[PEIND] AS [REN_PEIND],
	renp.[RETRO] AS [REN_RETRO],
	expp.[PREM] AS [EXP_PREM],
	expp.[LIMIT] AS [EXP_LIMIT],
	expp.[AGGLIMIT] AS [EXP_AGGLIMIT],
	expp.[DED] AS [EXP_DED],
	expp.[ATTACH] AS [EXP_ATTACH],
	expp.[PEIND] AS [EXP_PEIND],
	expp.[RETRO] AS [EXP_RETRO],
	expp.[COMM] AS [EXP_COMM],
	renp.[AWLOB] AS RENAWLOB,
	expp.[AWLOB] AS EXPAWLOB,
	renp.[STATUS] AS [REN_STATUS],
	expp.[STATUS] AS [EXP_STATUS],
	renp.[ADMITTED] AS [REN_ADMITTED],
	expp.[ADMITTED] AS [EXP_ADMITTED],
	renp.[OTHER_FACTOR] AS [REN_OTHER_FACTOR],
	expp.[OTHER_FACTOR] AS [EXP_OTHER_FACTOR],
	renp.[EXPSIZE] AS [EXPSIZE],
	renp.[EXPSIZEDESC] AS [EXPSIZEDESC],
	renp.[A_FACTOR] AS [A_FACTOR],
	renp.[EXPNAME1] AS [EXPNAME1],
	renp.[EXP] AS [REN_EXP],
	expp.[EXP] AS [EXP_EXP],
	renp.[EXPNAME2] AS [EXPNAME2],
	renp.[EXP2] AS [REN_EXP2],
	expp.[EXP2] AS [EXP_EXP2],
	renp.[EXPNAME3] AS [EXPNAME3],
	renp.[EXP3] AS [REN_EXP3],
	expp.[EXP3] AS [EXP_EXP3],
	CONVERT(NUMERIC(19, 8), 0) AS [REN_ILF],
	CONVERT(NUMERIC(19, 8), 0) AS [REN_DED_FACTOR],
	CONVERT(NUMERIC(19, 8), 0) AS [EXP_ILF],
	CONVERT(NUMERIC(19, 8), 0) AS [EXP_DED_FACTOR],
	CONVERT(NUMERIC(19, 8), (renp.[PREM] - expp.[PREM]) / NULLIF(expp.[PREM], 0)) AS [PREMIUM_CHANGE],
	CONVERT(NUMERIC(19, 8), (renp.[EXP] - expp.[EXP]) / NULLIF(expp.[EXP], 0)) AS [EXPOSURE_CHANGE],
	CONVERT(NUMERIC(19, 8), (renp.[LIMIT] - expp.[LIMIT]) / NULLIF(expp.[LIMIT], 0)) AS [LIMIT_CHANGE],
	CONVERT(NUMERIC(19, 8), (renp.[DED] - expp.[DED]) / NULLIF(expp.[DED], 0)) AS [DED_CHANGE],
	CONVERT(NUMERIC(19, 2), (renp.[TERM] - expp.[TERM]) / NULLIF(expp.[TERM], 0)) AS [TERM_CHANGE],
	CONVERT(NUMERIC(19, 8), (renp.[COMM] - expp.[COMM]) / NULLIF(expp.[COMM], 0)) AS [COMM_CHANGE],
	CONVERT(NUMERIC(19, 8), 0) AS [STEP_CHANGE],
	CONVERT(NUMERIC(19, 8), 0) AS [OTHER_CHANGE],
	rc.[Corp_Rate_Change_Perc] / 100.0 AS [RATE_CHANGE],
	rc.[Corp_Rate_Change_Perc] AS [RATE_CHANGE_PERC],
	rc.[Corp_Rate_Change_Perc] / 100.0 AS [RATE_CHANGE_ExclComm],
	rc.[EXPECTED_LOSS_RATIO_PERC] / 100.0 AS [EXPECTED_LOSS_RATIO],
	renp.[Year],
	renp.[Quarter],
	renp.[Month],
	CONVERT(VARCHAR(100), '') AS [Notes],
	CONVERT(VARCHAR(100), '') AS [Updated],
	renp.[PRODUCER],
	renp.[EFFDATE] AS [subeffdate2],
	renp.[Source],
	renp.[BRANCHDESC],
	renp.[TRXBRANCHBUCODE],
	CONVERT(NUMERIC(19, 8), (1 + (rc.[Corp_Rate_Change_Perc] / 100.0)) * ((1 - renp.[COMM]) / (1 - expp.[COMM])) - 1) AS [Management Rate Change],
	rc.[Corp_Rate_Change_Perc] / 100.0 AS [Rate Change Excl Comm],
	CONVERT(NUMERIC(19, 8), renp.[PREM] / NULLIF(NULLIF((1 + (rc.[Corp_Rate_Change_Perc] / 100.0)), 0), - 1)) AS [Notional Expiry Premium],
	CONVERT(NUMERIC(19, 8), (renp.[PREM] / (1 + NULLIF(NULLIF((1 + (rc.[Corp_Rate_Change_Perc] / 100.0)), 0), - 1))) * (rc.[Corp_Rate_Change_Perc] / 100))  AS [NXP Weight],
	renp.[Report Month],
	CONVERT(VARCHAR(20), CASE 
			WHEN LEFT(renp.[drbrokertype], 4) IN ('Reta', 'Brok')
				THEN 'Retail'
			WHEN LEFT(renp.[drbrokertype], 4) IN ('Spec', 'Whol')
				THEN 'Wholesale'
			ELSE 'Other'
			END) AS [Wholesale/Retail],
	renp.[PRODUCER] AS [Updated Producer],
	CONVERT(VARCHAR(100), renp.[BRKRGRP_NAME]) AS [BrokerGroup],
	CONVERT(BIT, 0) AS [Former RPG],
	CONVERT(BIT, CASE 
			WHEN RIGHT(renp.[GOAL_GROUP], 6) = 'Excess' AND LEFT(renp.[PRODUCT], 4) = 'Casu'
				THEN 1
			ELSE 0
			END) AS [XS and Not RPG?],
	renp.[Concat ID],
	CONVERT(NUMERIC(19, 2), 0) AS [GL RC],
	CONVERT(NUMERIC(19, 2), 0) AS [Auto RC],
	CONVERT(NUMERIC(19, 2), 0) AS [GL Adj Ren Prem],
	CONVERT(NUMERIC(19, 2), 0) AS [Auto Adj Ren Prem],
	CONVERT(NUMERIC(19, 2), 0) AS [GL RC Weight],
	CONVERT(NUMERIC(19, 2), 0) AS [Auto RC Weight],
	CONVERT(NUMERIC(19, 2), (renp.[PREM] * (100 - renp.[COMM])) / (100 + NULLIF(rc.[Corp_Rate_Change_Perc], - 100))) AS [NET GL Adj Ren Prem],
	CONVERT(NUMERIC(19, 2), ((renp.[PREM] * (100 - renp.[COMM])) / (100 + NULLIF(rc.[Corp_Rate_Change_Perc], - 100))) * (rc.[Corp_Rate_Change_Perc] / 100.0)) AS [Net GL Weight],
	renp.[SUBBOUNDDATE] AS SUBBOUNDDATE,
	expp.[DR_AUTO_PRIMARY_LIMIT] AS EXP_DR_AUTO_PRIMARY_LIMIT,
	expp.[DR_PRODUCT_PRIMARY_LIMIT] AS EXP_DR_PRODUCT_PRIMARY_LIMIT,
	expp.[DR_PREMOPS_PRIMARY_LIMIT] AS EXP_DR_PREMOPS_PRIMARY_LIMIT,
	renp.[DR_AUTO_PRIMARY_LIMIT] AS REN_DR_AUTO_PRIMARY_LIMIT,
	renp.[DR_PRODUCT_PRIMARY_LIMIT] AS REN_DR_PRODUCT_PRIMARY_LIMIT,
	renp.[DR_PREMOPS_PRIMARY_LIMIT] AS REN_DR_PREMOPS_PRIMARY_LIMIT,
	/*expp.[Minimum_UL_Attachment] AS EXP_Minimum_UL_Attachment,
	expp.[Layer_Bot] AS EXP_Layer_Bot,
	expp.[Layer_Top] AS EXP_Layer_Top,
	renp.[Minimum_UL_Attachment] AS REN_Minimum_UL_Attachment,
	renp.[Layer_Bot] AS REN_Layer_Bot,
	renp.[Layer_Top] AS REN_Layer_Top,
	*/renp.[OCC_EXCH_RT] AS REN_OCC_EXCH_RT,
	renp.[OCC_ATTACH] AS REN_OCC_ATTACH,
	renp.[OCC_PART_OF] AS REN_OCC_PART_OF,
	renp.[OCC_LIMIT] AS REN_OCC_LIMIT,
	expp.[OCC_EXCH_RT] AS EXP_OCC_EXCH_RT,
	expp.[OCC_ATTACH] AS EXP_OCC_ATTACH,
	expp.[OCC_PART_OF] AS EXP_OCC_PART_OF,
	renp.[UW_FirstName] AS REN_UW_FirstName,
	renp.[UW_LastName] AS REN_UW_LastName,
	expp.[UW_FirstName] AS EXP_UW_FirstName,
	expp.[UW_LastName] AS EXP_UW_LastName,
	rc.[Corp_Rate_Change_Perc] AS [Dragon RC],
	CASE renp.[GOAL_GROUP] 
	WHEN 'Lawyers' 
	THEN
		CASE renp.[ADMITTED]
		WHEN 'No'
			THEN 'Surplus'
		ELSE CASE 
				WHEN renp.[EXP] IS NULL THEN NULL
				WHEN renp.[EXP] <= 2
					THEN CASE 
							WHEN renp.[ACCSTATE] = 'FL'
								THEN 'Adm - 1 to 2 - FL'
							ELSE 'Adm - 1 to 2 - CW Ex FL'
							END
				WHEN renp.[EXP] <= 4
					THEN 'Adm - 3 to 4'
				ELSE 'Adm - 5 to 25'
				END
		END
	END AS [Strategy_Group],
	renp.[UpdateDate]
FROM ctePolicy AS renp 
LEFT JOIN EDW_STAGING.DBO.TBL_PRICING_PMD rc ON rc.[policynumber] = renp.[POLICYNUMBER] --AND (renp.[Source] <> 'WEBSURE' OR rc.POLICY_SECT_CD = renp.PLCY_SECT_CD)
LEFT JOIN ctePolicy AS expp ON renp.[PLCY_RENEW_OF] = expp.[POLICYNUMBER]
WHERE 1=1
--AND renp.[STATUS] IN ('Booked','Renewed') Move this filter to VIEW [dbo].[vw_LOOKUP_ACTUARIAL_RATE_MONITOR] so that cancelled policies are reflected as such in staging table


