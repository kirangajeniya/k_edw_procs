
CREATE   VIEW [dbo].[vw_LOOKUP_ACTUARIAL_RATE_MONITOR_DRAGON]
AS

WITH ctePolicy
AS (
	SELECT 
		CONVERT(VARCHAR(100), ls.SUBPOLICYNO + '/' + CONVERT(VARCHAR(20), ls.SUBID)) AS [POLICYNUMBER],
		CONVERT(VARCHAR(100), vesa.SUBLINEOFBUSINESS COLLATE Latin1_General_CI_AI) AS [LOB],
		CONVERT(VARCHAR(100), CASE
								WHEN (ls.[SUBPRODUCT] LIKE 'Force%' OR ls.[SUBPRODUCT] LIKE 'Healthcare F%') AND NOT ls.[SUBPRODUCT] = 'ForceField Director/Officers Liability (Public Companies)'
								THEN 
									CASE expo.[SUBGOALGROUP]
									WHEN 'Healthcare - Management Liability' THEN 'Healthcare ForceField'
									WHEN 'Directors & Officers - Public' THEN 'ForceField Public'
									ELSE 'Forcefield'
									END
								ELSE expo.SUBGOALGROUP 
								END) AS [GOAL_GROUP],
		CONVERT(VARCHAR(100), ls.SUBACCID) COLLATE Latin1_General_CI_AI AS [ACCID],
		ls.SUBPOLICYSTATE AS [ACCSTATE],
		ls.SUBPRODUCT AS [PRODUCT],
		CASE 
			WHEN ls.[SUBPRODUCT] =  'Casualty Multi-line'
				THEN CONCAT (
						ls.[SUBPRODUCT],
						' - Excess'
						)
			WHEN ls.[SUBPRODUCT] =  'Directors/Officers Liability (Broad Form)' THEN
				CASE 
					WHEN vesa.[SUBPLANGROUP] = 'HC D&O Broad Form' THEN 'DOBroadHC'
					WHEN ls.[SUBPUBLIC] = 'N' THEN 'DOBroadPrv'
					ELSE 'DOBroadPub'
				END
			WHEN ls.[SUBPRODUCT] =  'Directors/Officers Liability (Private Companies)' THEN
				CASE 
					WHEN ls.[SUBPUBLIC] = 'Y' THEN 'DOPrivate-Public'
					ELSE 'DOPrivate-Private'
				END
			WHEN ls.[SUBPRODUCT] =  'Directors/Officers Liability (Public Companies)' THEN
				CASE 
					WHEN ls.[SUBPUBLIC] = 'N' THEN 'DOPublic-Private'
					ELSE 'DOPublic-Public'
				END
			WHEN ls.[SUBPRODUCT] =  'Fiduciary Liability' THEN
				CASE 
					WHEN ls.[SUBPUBLIC] = 'Y' THEN 'Fiduciary Liability-Public'
					ELSE 'Fiduciary Liability-Private/NFP'
				END
			WHEN ls.[SUBPRODUCT] =  'Management Liability' THEN
				CASE 
					WHEN ls.[SUBPROGRAM] LIKE '%i-bind%' THEN 'Mgmtliab-ibind'
					ELSE 'Mgmtliab'
				END
			WHEN ls.[SUBPRODUCT] =  'Management Liability - Not-For-Profit' THEN
				CASE 
					WHEN ls.[SUBPROGRAM] LIKE '%i-bind%' THEN 'Mgmtliab-NPF-ibind'
					ELSE 'Mgmtliab-NFP'
				END
			WHEN ls.[SUBPRODUCT] =  'Medical Malpractice Umbrella' THEN
				CASE 
					WHEN expo.[SUBGOALGROUP] = 'K&B Senior Living Program' THEN 'K&B Senior Living Program'
					WHEN ls.[TYPE_OF_ORG] = 'M - OPO' THEN 'Medical Malpractice Organ Procurement Organizations'
					ELSE 'Medical Malpractice Umbrella'
				END
			WHEN ls.[SUBPRODUCT] =  'Specified Professions Professional Liability' THEN
				CASE 
					WHEN ls.[SUBPROGRAM] LIKE '%i-bind%' THEN 'SPPL-ibind'
					ELSE 'SPPL'
				END
			WHEN expo.[SUBGOALGROUP] IN ('General Casualty - Primary', 'General Casualty - Excess') THEN
				CASE 
					WHEN expo.[SUBGOALGROUP] = 'General Casualty - Excess' THEN ls.[SUBPRODUCT] + ' - Excess'
					ELSE ls.[SUBPRODUCT] + ' - Primary'
				END
			WHEN ls.[SUBPRODUCT] IN ('Foreign Voluntary Workers Compensation', 'Defense Base Act') THEN
				ls.[SUBPRODUCT] + ' - Primary'
			ELSE ls.[SUBPRODUCT]
		END AS [Product_Expanded],
		CONVERT(VARCHAR(50), '') AS [Cov],
		ls.SUBPOLICYNO AS [SUBPOLICYNO],
		CONVERT(VARCHAR(100), RTRIM(expo.ACCNAME)) AS [ACCNAME],
		CONVERT(VARCHAR(30), expo.ACCNFP) AS [ACCNFP],
		ls.[TYPE_OF_ORG] /*expo.S1VALUE*/ AS [TYPE_OF_ORG],
		ls.SUBPUBLIC AS [SUBPUBLIC],
		-- for consideration. convert CASE code below to a UDF?  RateMonitoring.ufn_GetDOReportingGroup(params)?
		CASE 
			WHEN ls.TYPE_OF_ORG LIKE 'FI -%'
				THEN 'D&O FI'
			WHEN expo.[SUBGOALGROUP] = 'Directors & Officers - Public' AND ls.TYPE_OF_ORG = 'CML - Other Commercial D&O' AND ls.[SUBPUBLIC] = 'N'
				THEN 'D&O FI'
			WHEN expo.[SUBGOALGROUP] = 'Directors & Officers - Public' AND ls.[SUBPUBLIC] = 'Y'
				THEN 'D&O Public'
			WHEN expo.[SUBGOALGROUP] = 'Directors & Officers - Private/NFP' AND ls.[SUBPUBLIC] = 'Y'
				THEN 'D&O Private (Micro-Cap)'
			WHEN expo.[SUBGOALGROUP] = 'Directors & Officers - Private/NFP' AND ls.[SUBPUBLIC] = 'N'
				THEN 'D&O Private'
			ELSE ''
			END AS [DOReporting Group],
		ls.SUBTREATYALLOC AS [TREATY],
		ls.SUBID AS [SUBID],
		CONVERT(DATE, ls.SUBEFFDATE) AS [EFFDATE],
		CONVERT(DATE, ls.SUBEXPDATE) AS [EXPDATE],
		CONVERT(NUMERIC(19, 14), CONVERT(NUMERIC(19, 12), DATEDIFF(DAY, ls.SUBEFFDATE, ls.SUBEXPDATE)) / 365.0) AS [TERM],
		CONVERT(NUMERIC(19, 14), ls.SUBCOMMRATE) AS [COMM],
		ls.SUBRENEWALINDICATOR AS [SUBRENEWALINDICATOR],
		ls.SUBPREMIUMEXCLENDORSEMENTS AS [PREM],
		CONVERT(NUMERIC(19, 4), 
			CASE /* this needs review */
			WHEN ls.[SUBPRODUCT] = 'Environmental PEP'
				THEN ls.[SUBLIMIT3]
			WHEN ls.[SUBPRODUCT] = 'Contractors Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'CM'
				THEN ls.[SUBLIMIT2]
			WHEN ls.[SUBPRODUCT] = 'Contractors Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'OCC'
				THEN ls.[SUBLIMIT1]
			WHEN ls.[SUBPRODUCT] = 'Contractors Professional and Pollution Liability'
				THEN ls.[SUBLIMIT8]
			WHEN ls.[SUBPRODUCT] = 'Scheduled Location Pollution Legal Liability'
				THEN CASE 
						WHEN ls.[SUBLIMIT3] > 0
							THEN ls.[SUBLIMIT3]
						WHEN ls.[SUBLIMIT1] > 0
							THEN ls.[SUBLIMIT1]
						ELSE ls.[SUBLIMIT7]
						END
			WHEN ls.[SUBLIMIT1] > 0
				THEN ls.[SUBLIMIT1]
			ELSE ls.[SUBLIMIT3]
			END) AS [LIMIT],
		CASE 
			WHEN vesa.POLICYCOVERAGETYPECODE = 'CM'
				THEN 'Claims Made'
			WHEN vesa.POLICYCOVERAGETYPECODE = 'OCC'
				THEN 'Occurrence'
			ELSE ''
			END AS [Text1],
		CONVERT(NUMERIC(19, 4), 
			CASE /* this needs review */
			WHEN ls.[SUBPRODUCT] = 'Environmental PEP'
				THEN ls.[SUBLIMIT1]
			WHEN ls.[SUBPRODUCT] = 'Contractors Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'CM'
				THEN ls.[SUBLIMIT1]
			WHEN ls.[SUBPRODUCT] = 'Contractors Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'OCC'
				THEN ls.[SUBLIMIT2]
			WHEN ls.[SUBPRODUCT] = 'Contractors Professional and Pollution Liability'
				THEN ls.[SUBLIMIT9]
			WHEN ls.[SUBPRODUCT] = 'Scheduled Location Pollution Legal Liability'
				THEN CASE 
						WHEN ls.[SUBLIMIT4] > 0
							THEN ls.[SUBLIMIT4]
						WHEN ls.[SUBLIMIT2] > 0
							THEN ls.[SUBLIMIT2]
						ELSE ls.[SUBLIMIT8]
						END
			WHEN ls.[SUBLIMIT2] > 0
				THEN ls.[SUBLIMIT2]
			ELSE ls.[SUBLIMIT4]
			END) AS [AGGLIMIT],
		CONVERT(NUMERIC(19, 4), 
			CASE 
			WHEN ls.[SUBPRODUCT] = 'Environmental PEP'
				THEN ls.SUBDED3
			WHEN ls.[SUBPRODUCT] = 'Contractors Professional and Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'CM' AND vesa.[SUBPRIMARYEXCESS] = 'Primary'
				THEN ls.SUBDED1
			WHEN ls.[SUBPRODUCT] = 'Contractors Professional and Pollution Liability' AND vesa.POLICYCOVERAGETYPECODE = 'OCC' AND vesa.[SUBPRIMARYEXCESS] = 'Primary'
				THEN CASE 
						WHEN ls.SUBDED3 > 0
							THEN ls.SUBDED3
						ELSE ls.SUBDED1
						END
			WHEN ls.[SUBPRODUCT] = 'Scheduled Location Pollution Legal Liability'
				THEN CASE 
						WHEN ls.SUBDED2 > 0
							THEN ls.SUBDED2
						WHEN ls.SUBDED1 > 0
							THEN ls.SUBDED1
						ELSE ls.SUBDED4
						END
			WHEN ls.[SUBPRODUCT] LIKE 'Medical%' OR ls.[SUBPRODUCT] LIKE 'Force%' OR ls.[SUBPRODUCT] LIKE 'Profess%' OR ls.[SUBPRODUCT] = 'Directors/Officers Liability Healthcare'
				THEN IIF(ls.SUBDED1 > ls.SUBDED3, ls.SUBDED1, ls.SUBDED3)
			WHEN ls.[SUBPRODUCT] LIKE 'Directors%'
				THEN ls.SUBDED3
			ELSE ls.SUBDED1
			END) AS [DED],
		CONVERT(NUMERIC(19, 4), ISNULL(ls.SUBATTACHPOINT, 0)) AS [ATTACH],
		ls.SUBPRIMARYEXCESS AS [PEIND],
		CONVERT(DATE, ls.SUBRETRODATE) AS [RETRO],
		CONVERT(VARCHAR(100), vesa.SUBAWLOB COLLATE Latin1_General_CI_AI) AS [AWLOB],
		ls.SUBSTATUS AS [STATUS],
		ls.SUBADMITTED AS [ADMITTED],
		1 AS [OTHER_FACTOR],
		CONVERT(VARCHAR(100), expo.EXPSIZE) AS [EXPSIZE],
		CONVERT(VARCHAR(100), expo.EXPSIZEDESC) AS [EXPSIZEDESC],
		CONVERT(VARCHAR(30), expo.EXPAFACTOR) AS [A_FACTOR],
		expo.EXPNAME1 AS [EXPNAME1],
		IIF(CAST(expo.EXPVALUE1 AS FLOAT) > 0, CAST(expo.EXPVALUE1 AS FLOAT), 0) AS [EXP],
		expo.EXPNAME2 AS [EXPNAME2],
		IIF(CAST(expo.EXPVALUE2 AS FLOAT) > 0, CAST(expo.EXPVALUE2 AS FLOAT), 0) AS [EXP2],
		expo.EXPNAME3 AS [EXPNAME3],
		IIF(CAST(expo.EXPVALUE3 AS FLOAT) > 0, CAST(expo.EXPVALUE3 AS FLOAT), 0) AS [EXP3],
		CONVERT(NUMERIC(19, 8), 0) AS [ILF],
		CONVERT(NUMERIC(19, 8), 0) AS [DED_FACTOR],
		CONVERT(NUMERIC(19, 8), 0) AS [EXP_ILF],
		CONVERT(NUMERIC(19, 8), 0) AS [EXP_DED_FACTOR],
		DATEPART(Year, ls.[SUBEFFDATE]) AS [Year],
		DATEPART(Quarter, ls.[SUBEFFDATE]) AS [Quarter],
		DATEPART(Month, ls.[SUBEFFDATE]) AS [Month],
		CONVERT(VARCHAR(100), '') AS [Notes],
		CONVERT(VARCHAR(100), '') AS [Updated],
		CONVERT(DATE, ls.[SUBEFFDATE]) AS [subeffdate2],
		vesa.[BRANCHDESC] COLLATE Latin1_General_CI_AI  AS [BRANCHDESC],
		CONVERT(VARCHAR(50), 'Dragon') AS [Source],
		CONVERT(VARCHAR(10), DATENAME(MONTH, ls.[SUBEFFDATE])) AS [Report Month],
		CONVERT(BIT, CASE 
				WHEN RIGHT(expo.SUBGOALGROUP, 6) = 'Excess' AND LEFT(ls.SUBPRODUCT, 4) = 'Casu'
					THEN 1
				ELSE 0
				END) AS [XS and Not RPG?],
		CONVERT(VARCHAR(100), ls.SUBPOLICYNO + '/' + CONVERT(VARCHAR(20), ls.SUBID)) AS [Concat ID],
		vesa.[SUBBOUNDDATE] AS [SUBBOUNDDATE],
		CONVERT(NUMERIC(19,4), vesa.[SUBAUTOPRIMARYLIMIT]) AS [DR_AUTO_PRIMARY_LIMIT],
		CONVERT(NUMERIC(19,4), vesa.[SUBPRODUCTSPRIMARYLIMIT]) AS [DR_PRODUCT_PRIMARY_LIMIT],
		CONVERT(NUMERIC(19,4), vesa.[SUBPREMOPSPRIMARYLIMIT]) AS [DR_PREMOPS_PRIMARY_LIMIT],
		(
			SELECT MAX(v)
			FROM (
				VALUES (ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBAUTOPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPRODUCTSPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPREMOPSPRIMARYLIMIT), 0))
				) AS value(v)
			) AS [Minimum_UL_Attachment],
		(
			SELECT MAX(v)
			FROM (
				VALUES (ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBAUTOPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPRODUCTSPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPREMOPSPRIMARYLIMIT), 0))
				) AS value(v)
			) + (CONVERT(NUMERIC(19, 4), vesa.SUBATTACHPOINT) * vesa.EXCHANGE_RATE) AS [Layer_Bot],
		(
			(
				CASE ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPARTOFLIMIT), 0)
					WHEN 0
						THEN ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBINDLIMIT), 0)
					ELSE ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPARTOFLIMIT), 0)
					END + ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBATTACHPOINT), 0)
				) * vesa.EXCHANGE_RATE
			) + (
			SELECT MAX(v)
			FROM (
				VALUES (ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBAUTOPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPRODUCTSPRIMARYLIMIT), 0)),
					(ISNULL(CONVERT(NUMERIC(19, 4), vesa.SUBPREMOPSPRIMARYLIMIT), 0))
				) AS value(v)
			) AS [Layer_Top],
		CONVERT(NUMERIC(38,15), vesa.EXCHANGE_RATE) AS [OCC_EXCH_RT],
		CONVERT(NUMERIC(19, 4), vesa.SUBATTACHPOINT) * vesa.EXCHANGE_RATE AS [OCC_ATTACH],
		CONVERT(NUMERIC(19, 4), vesa.SUBPARTOFLIMIT) * vesa.EXCHANGE_RATE AS [OCC_PART_OF],
		CONVERT(NUMERIC(19, 4), vesa.SUBINDLIMIT) * vesa.EXCHANGE_RATE AS [OCC_LIMIT],
		ls.SUBUNDFIRSTNAME AS [UW_FirstName],
		ls.SUBUNDLASTNAME AS [UW_LastName],
		ls.[SUBPRODID],
		ROW_NUMBER() OVER (PARTITION BY  ls.[SUBPOLICYNO] ORDER BY CASE WHEN ls.[SUBSTATUS] = 'Bound' AND ISNULL(ls.SUBPREMIUMEXCLENDORSEMENTS, 0) <> 0 THEN 1 ELSE 2 END, ls.SUBID) AS [PolicySequence],  --effectively shifting cancelled policies to the end of the sequence so they won't be picked up as renewed
		(SELECT MAX(UpdateDate)
        FROM (VALUES (ls.[LastUpdateDate]), (vesa.[LastUpdateDate])) AS AllUpdateDates(UpdateDate)) AS [UpdateDate]
	FROM [dbo].[LOOKUP_SUBMISSION] AS ls 
	JOIN [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC] AS vesa ON ls.[SUBID] = vesa.[SUBID]
	JOIN [dbo].[DRG_V_DW_EXPOSURES] AS expo ON ls.[SUBID] = expo.[SUBID]

	WHERE ls.[SUBSTATUS] IN ('Bound', 'Canceled')
	)
	
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SELECT CASE 
		WHEN expp.[SUBID] IS NULL
			THEN 'New Business'
		ELSE 'Renewal'
		END AS [BusinessType],
	renp.[POLICYNUMBER],
	larm.[EXCLUDED_REPORTING],
	larm.[PREMIUM_BELOW_MIN_PREM],
	-- Rate Change exclusions require prior approval from Actuarial. Please check the box if approved.
	CASE 
		WHEN larm.[EXCLUDED_REPORTING_APPROVAL] = 'Approved from Actuarial'
			THEN 'Yes'
		ELSE ''
		END AS [EXCLUDED_REPORTING_APPROVAL],
	-- IIF('Should Rate Change be Excluded for Reporting Purposes?' = 'Yes' AND 'Rate Change exclusions require prior approval from Actuarial. Please check the box if approved.' ='Yes','Exclude', 'Yes')
	CASE 
		WHEN larm.[EXCLUDED_REPORTING_APPROVAL] = 'Approved from Actuarial' AND larm.[EXCLUDED_REPORTING] = 'Yes'
			THEN 'Exclude'
		ELSE 'Yes'
		END AS [RATE_CHANGE_EXCLUDED],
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
	renp.[AWLOB] AS [RENAWLOB],
	expp.[AWLOB] AS [EXPAWLOB],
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
	CONVERT(NUMERIC(19, 8), larm.[RATE_CHANGE_PERC] / 100.0) AS [RATE_CHANGE],
	CONVERT(NUMERIC(19, 8), larm.[RATE_CHANGE_PERC]) [RATE_CHANGE_PERC],
	CONVERT(NUMERIC(19, 8), larm.[RATE_CHANGE_PERC] / 100.0) AS [RATE_CHANGE_ExclComm],
	CONVERT(NUMERIC(19, 8), larm.[EXPECTED_LOSS_RATIO_PERC] / 100.0) AS [EXPECTED_LOSS_RATIO],
	renp.[Year],
	renp.[Quarter],
	renp.[Month],
	CONVERT(VARCHAR(100), '') AS [Notes],
	CONVERT(VARCHAR(100), '') AS [Updated],
	prod.[PRODNAME] COLLATE Latin1_General_CI_AI AS [PRODUCER],
	renp.[EFFDATE] AS [subeffdate2],
	--CONVERT(VARCHAR(100), '')																		AS [RateChgUpdated],
	CONVERT(VARCHAR(50), 'Dragon') AS [Source],
	renp.[BRANCHDESC] AS [BRANCHDESC],
	br.[BUSINESSUNITCODE] COLLATE Latin1_General_CI_AI AS [TRXBRANCHBUCODE],
	/* (1+[@[RATE_CHANGE_ExclComm]])*((1-[@[REN_COMM]])/(1-[@[EXP_COMM]]))-1 */
	CONVERT(NUMERIC(19, 8), (1 + (larm.[RATE_CHANGE_PERC] / 100.0)) * ((1 - renp.[COMM]) / (1 - expp.[COMM])) - 1) AS [Management Rate Change],
	--0																								AS [Rate Change Excl Comm],
	CONVERT(NUMERIC(19, 8), larm.[RATE_CHANGE_PERC] / 100.0) AS [Rate Change Excl Comm],
	CONVERT(NUMERIC(19, 8), renp.[PREM] / NULLIF(NULLIF((1 + (larm.[RATE_CHANGE_PERC] / 100.0)), 0), - 1)) AS [Notional Expiry Premium],
	CONVERT(NUMERIC(19, 8), (renp.[PREM] / (1 + NULLIF(NULLIF((1 + (larm.[RATE_CHANGE_PERC] / 100.0)), 0), - 1))) * (larm.[RATE_CHANGE_PERC] / 100)) AS [NXP Weight],
	renp.[Report Month],
	CONVERT(VARCHAR(20), CASE 
			WHEN LEFT(prod.prodtype, 4) IN ('Reta', 'Brok')
				THEN 'Retail'
			WHEN LEFT(prod.prodtype, 4) IN ('Spec', 'Whol')
				THEN 'Wholesale'
			ELSE 'Other'
			END) AS [Wholesale/Retail],
	--CONVERT(VARCHAR(100), UW.[Wholesale / Retail])												AS [Wholesale/Retail],
	CONVERT(VARCHAR(100), prod.[PRODNAME]) COLLATE Latin1_General_CI_AI AS [Updated Producer],
	CONVERT(VARCHAR(100), mdm.[Broker Group_name]) COLLATE Latin1_General_CI_AI  AS [BrokerGroup],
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
	CONVERT(NUMERIC(19, 2), (renp.[PREM] * (100 - renp.[COMM])) / (100 + NULLIF(larm.[RATE_CHANGE_PERC], - 100))) AS [NET GL Adj Ren Prem],
	CONVERT(NUMERIC(19, 2), ((renp.[PREM] * (100 - renp.[COMM])) / (100 + NULLIF(larm.[RATE_CHANGE_PERC], - 100))) * (larm.[RATE_CHANGE_PERC] / 100.0)) AS [Net GL Weight],
	renp.[SUBBOUNDDATE] AS SUBBOUNDDATE,
	expp.[DR_AUTO_PRIMARY_LIMIT] AS EXP_DR_AUTO_PRIMARY_LIMIT,
	expp.[DR_PRODUCT_PRIMARY_LIMIT] AS EXP_DR_PRODUCT_PRIMARY_LIMIT,
	expp.[DR_PREMOPS_PRIMARY_LIMIT] AS EXP_DR_PREMOPS_PRIMARY_LIMIT,
	renp.[DR_AUTO_PRIMARY_LIMIT] AS REN_DR_AUTO_PRIMARY_LIMIT,
	renp.[DR_PRODUCT_PRIMARY_LIMIT] AS REN_DR_PRODUCT_PRIMARY_LIMIT,
	renp.[DR_PREMOPS_PRIMARY_LIMIT] AS REN_DR_PREMOPS_PRIMARY_LIMIT,
	expp.[Minimum_UL_Attachment] AS EXP_Minimum_UL_Attachment,
	expp.[Layer_Bot] AS EXP_Layer_Bot,
	expp.[Layer_Top] AS EXP_Layer_Top,
	renp.[Minimum_UL_Attachment] AS REN_Minimum_UL_Attachment,
	renp.[Layer_Bot] AS REN_Layer_Bot,
	renp.[Layer_Top] AS REN_Layer_Top,
	renp.[OCC_EXCH_RT] AS REN_OCC_EXCH_RT,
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
	CONVERT(NUMERIC(19, 8), larm.RATE_CHANGE_PERC) AS [Dragon RC],
	CASE renp.[GOAL_GROUP] 
	WHEN 'Lawyers' 
	THEN
		CASE renp.[ADMITTED]
		WHEN 'No'
			THEN 'Surplus'
		ELSE CASE 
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
	(SELECT MAX(UpdateDate)
        FROM (VALUES (renp.[UpdateDate]), (expp.[UpdateDate]), (larm.[TIMESTAMP])) AS AllUpdateDates(UpdateDate)) AS [UpdateDate]
FROM ctePolicy AS renp 
LEFT JOIN [dbo].[LOOKUP_ACTUARIAL_RATE_MONITOR] AS larm ON larm.[SUBID] = renp.[SUBID]
LEFT JOIN ctePolicy AS expp ON renp.[SUBPOLICYNO] = expp.[SUBPOLICYNO] AND renp.[PolicySequence] = expp.[PolicySequence] + 1 
LEFT JOIN [SRC_DRW_DB].[dbo].V_EDW_PRODUCER_ALL AS prod ON renp.[SUBPRODID] = prod.[PRODID]
LEFT JOIN [MDS].[mdm].[broker] AS mdm ON 'DRP' + prod.[PRODID] = mdm.[code]
LEFT JOIN [AW_SRC].[darwin].[DRAGON_BRANCH] AS br ON br.[BRANCHDESC] = renp.[BRANCHDESC]
WHERE ISNULL(larm.[COVERAGE_TYPE], 'Policy Level') = 'Policy Level'
--AND renp.[STATUS] = 'Bound'  Move this filter to VIEW [dbo].[vw_LOOKUP_ACTUARIAL_RATE_MONITOR] so that cancelled policies are reflected as such in staging table


