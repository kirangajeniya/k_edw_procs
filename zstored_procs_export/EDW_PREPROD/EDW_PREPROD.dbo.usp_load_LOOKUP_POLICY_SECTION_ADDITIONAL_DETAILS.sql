-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/15/2017	Kevin Broderick		Added cyber fields 
	**		03/16/2017  Max Gluzman			Added genius cyber data
	**		09/15/2020  Chris OToole		Added Terrorism Excluded field (EDW - 5787)
	**		2021-07-05	Gray Eastaugh		Union'd in Cyber exclusion data for Genius SD-157225
	**		2021-09-10	CDA					SD-148790: Changed JOIN to LEFT JOIN in second select of GENIUS_POOLRE Union
	**		2022-02-16	Sonal Pathak		SD-179825: Added new fields for Cyber
	**		2022-04-13	Sonal Pathak		SD-184182: Added missing field "BISecurityFailureLimit" to the main INSERT statement
	**		2022-10-04	Sonal Pathak		SD-195602: Added data for Dragon policies and included new field called "TriaEligible"
	**		2022-11-07	Sonal Pathak		SD-213173: Use different field for populating ExclusionClauseCode and use lookup table for populating ExclusionClauseDescription for Genius
	**		2023-02-14  Subodh Kulkarni		SD-225689 : For Genius ->need to use different value list table to populate ExclusionClauseCode
    **      2023-06-07  Subodh Kulkarni		SD-240795 Cyber Fields OpenBox flags fix
	**      2024-09-13  Robert Mc Gonigle   SF-266 Added new Genius InsurancePoolClass fields.
	**		2025-09-11	CDA					SD-361601 Change from left outer join on genius_cyba
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS;

		--SF-266

		select DISTINCT mst.MAPORF AS PolicyNumber, a.MYCO06 AS InsurancePoolClassClassificationCode
		, c.AVAVDS AS InsurancePoolClass
		, MPD.MSTR_PLCY_2 BE_ID  -- section detail level
		INTO #GENIUS_InsurancePoolClass
		from src_genius_db.dbo.ZUMADF00_Master mst  -- master policy
		inner join src_genius_db.dbo.ZUCODF00_Coverage cov  -- coverage
		on mst.MAMANU = cov.COMANU
		and mst.MAMASE = cov.COMASE
		left join src_genius_db.dbo.ZUM0DF00 b  -- coverage to extension detail link
		ON  cov.COMANU = b.M0MANU
		AND cov.COMASE = b.M0MASE
		AND cov.CORKRS = b.M0RKRS
		AND cov.COSDSQ = b.M0SDSQ
		AND cov.COCVSQ = b.M0CVSQ
		left join src_genius_db.dbo.ZUMYDF00 a  --  extension detail
		ON b.M0EDSG = a.MYEDSG
		left join src_genius_db.dbo.ZHAVDF00_Value c  -- Value. Defines the description of the one-character multi-use code
		ON a.MYCO06 = c.AVAVCD
		AND c.AVVLCD = 'GC'
		LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON 1 = 1
		AND MPD.policy_source = 'GENIUS'
		AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = cov.COMANU  -- JOIN at the section detail level for consistency with the other records/categories in this table, although we could join at coverage level
		+ cov.COMASE
		+ cov.CORKRS
		+ cov.COSDSQ
		where
		cov.COCTCO = 'PREM'
		AND c.AVAVDS IS NOT NULL
		AND c.AVAVDS != 'N/A'
		AND COALESCE(MPD.BE_ID, 'X') <> 'X'
		--ORDER BY 1, 2, 3, 4

		-- End SF-266


        ;WITH    GENIUS_CYBER
                  AS ( SELECT  DISTINCT
                                MAPORF AS PolicyNumber ,
			--COMANU+	COMASE+CORKRS+	COSDSQ+COCVSQ COLLATE DATABASE_DEFAULT AS BEID	,
                              	MPD.MSTR_PLCY_2 BE_ID , -- use pol sect det BE_ID
			--COSDSQ AS Section,
                                MYCO02 AS CyberCoverageCode ,
                                ISNULL(ZHAVDF00_CY.AVAVDS, '') AS CyberCoverageDescription ,
                                MYCO06 AS SubLimitDescriptionCode ,
                                ISNULL(S.NRNRNR, '') AS SubLimitDescriptionDescription ,
								--ISNULL(ZHAVDF00_CE.AVAVDS, '') AS ExclusionClauseCode  ,
								ISNULL(ZHAVDF00_CE.CVV235, '') AS ExclusionClauseCode  ,--Change of Value List Table  SD-225689
                                MYCO01 CyberCoverageExplicitlyIncluded ,
                                MYENU1 AS AWCybersubLimit ,
                                MYCO04 AS SystemInterruptionIncluded ,
                                MYCO05 AS ContingentBIIncluded ,
                                '' ComputerSystemsNonPhysDamageIncluded ,
                                MYCO09 AS WarExcluded ,
                                MYC010 AS NCBRExcluded,
								MYCO11 AS TerrorismExcluded,  -- change EDW - 5787
----------------NEW FIELDS - -- change EDW - SD-179825 (BI = Business Interruption)
                                MYC112 AS BIIncluded, -- Y or N
                                MYENU2 AS BISecurityFailureLimit,
                                MYENU3 AS BISystemFailureLimit,
                                MYENU4 AS BIContigentSecurityFailureLimit,
                                MYENU5 AS BIContingentSystemFailureLimit,
                                MYENU6 AS BIWaitingHours
--------------------------------
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON COMANU = M0MANU
                                                              AND COMASE = M0MASE
                                                              AND CORKRS = M0RKRS
                                                              AND COSDSQ = M0SDSQ
                                                              AND COCVSQ = M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ON M0EDSG = MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON COMANU = MAMANU
                                                              AND COMASE = MAMASE
                                LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAVDF00_CY ON ZHAVDF00_CY.AVVLCD = 'CY'
                                                              AND ZHAVDF00_CY.AVAVCD = MYCO02
                                --SD-225689: new Value List table  instead of ZHAVDF00_Value using ZHCVDF00
								--LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAVDF00_CE ON ZHAVDF00_CE.AVVLCD = 'CE'
                                                              --AND ZHAVDF00_CE.AVAVCD = MYCO08
								LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHAVDF00_CE 
													ON (MYCO08 = ZHAVDF00_CE.CVV243 AND ZHAVDF00_CE.CVVG01 = 'CE') -- new Value List  SD-225689
                                LEFT JOIN ( SELECT  RIGHT('000'
                                                          + CAST(b.NRNRSQ AS VARCHAR(3)),
                                                          3) NRNRSQ ,
                                                    SUBSTRING(b.NRNRNR, 5,
                                                              LEN(NRNRNR) - 4) NRNRNR
                                            FROM    SRC_GENIUS_DB.dbo.ZUMQDF00 a
                                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine b ON a.MQNRGU = b.NRNRGU
                                            WHERE   a.MQEDDC = 'CYBFLD'
                                          ) S ON MYCO06 = S.NRNRSQ
                                LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = COMANU
                                                              + COMASE
                                                              + CORKRS
                                                              + COSDSQ
                                                              --+ COCVSQ --Kalido issue with Genius coverages not coming through so join at section level
                       WHERE    COCTCO = 'CYBF'
                                AND COALESCE(MYCO02, '') <> ''
                                AND COALESCE(MPD.BE_ID, 'X') <> 'X'
							UNION /* Added by Gray E.  2021-07-05  union in the policies that have specific Cyber exclusions the where closer in original query above filters these out with COALESCE(MYCO02, '') <> '' */
			SELECT  DISTINCT
                                MAPORF AS PolicyNumber ,
                              	MPD.MSTR_PLCY_2 BE_ID , 
                                MYCO02 AS CyberCoverageCode ,
                                '' AS CyberCoverageDescription ,
                                MYCO06 AS SubLimitDescriptionCode ,
                                ISNULL(S.NRNRNR, '') AS SubLimitDescriptionDescription ,
                                --ISNULL(ZHAVDF00_CE.AVAVDS, '') AS ExclusionClauseCode ,
								ISNULL(ZHAVDF00_CE.CVV235, '') AS ExclusionClauseCode  ,--Change of Value List Table  SD-225689
                                MYCO01 CyberCoverageExplicitlyIncluded ,
                                MYENU1 AS AWCybersubLimit ,
                                MYCO04 AS SystemInterruptionIncluded ,
                                MYCO05 AS ContingentBIIncluded ,
                                '' ComputerSystemsNonPhysDamageIncluded ,
                                MYCO09 AS WarExcluded ,
                                MYC010 AS NCBRExcluded,
								MYCO11 AS TerrorismExcluded ,  
------------------NEW FIELDS - -- change EDW - SD-179825  (BI = Business Interruption)
                                MYC112 AS BIIncluded, 
                                MYENU2 AS BISecurityFailureLimit,
                                MYENU3 AS BISystemFailureLimit,
                                MYENU4 AS BIContigentSecurityFailureLimit,
                                MYENU5 AS BIContingentSystemFailureLimit,
                                MYENU6 AS BIWaitingHours
----------------------------------
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON COMANU = M0MANU
                                                              AND COMASE = M0MASE
                                                              AND CORKRS = M0RKRS
                                                              AND COSDSQ = M0SDSQ
                                                              AND COCVSQ = M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ON M0EDSG = MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON COMANU = MAMANU
                                                              AND COMASE = MAMASE
								
								--SD-225689: new Value List table  instead of ZHAVDF00_Value using ZHCVDF00
								--changed from JOIN to LEFT JOIN
                                --LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAVDF00_CE ON ZHAVDF00_CE.AVVLCD = 'CE'
                                --                              AND ZHAVDF00_CE.AVAVCD = MYCO08
								LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHAVDF00_CE 
													ON (MYCO08 = ZHAVDF00_CE.CVV243 AND ZHAVDF00_CE.CVVG01 = 'CE') --new Value List  SD-225689
                                LEFT JOIN ( SELECT  RIGHT('000'
                                                          + CAST(b.NRNRSQ AS VARCHAR(3)),
                                                          3) NRNRSQ ,
                                                    SUBSTRING(b.NRNRNR, 5,
                                                              LEN(NRNRNR) - 4) NRNRNR
                                            FROM    SRC_GENIUS_DB.dbo.ZUMQDF00 a
                                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine b ON a.MQNRGU = b.NRNRGU
                                            WHERE   a.MQEDDC = 'CYBFLD'
                                          ) S ON MYCO06 = S.NRNRSQ
                                LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = COMANU
                                                              + COMASE
                                                              + CORKRS
                                                              + COSDSQ
                       WHERE    COCTCO = 'CYBF'
                                AND COALESCE(MYCO02, '') = ''
                                AND COALESCE(MPD.BE_ID, 'X') <> 'X'


                     ),
			GENIUS_CYBA
                  AS ( SELECT  DISTINCT
                                MAPORF AS PolicyNumber ,
                              	MPD.MSTR_PLCY_2 BE_ID , -- use pol sect det BE_ID
                                MYCO01 AS NetworkSecurityLiability,        -- Network Security Liability Limit? = Y or N
                                MYENU1 AS NetworkSecurityLiabilityLimit,   -- 0.00 (Decimal Value)
                                MYCO02 AS PrivacyLiability,                -- Privacy Liability Limit? = Y or N
                                MYENU2 AS PrivacyLiabilityLimit,           -- 0.00 (Decimal Value)
                                MYC103 AS MediaLiability,                  -- Media Liability Limit? = Y or N
                                MYENU3 AS MediaLiabilityLimit,             -- 0.00 (Decimal Value)
                                MYCO04 AS BreachResponse,                  -- Breach Response Limit? = Y or N
                                MYENU4 AS BreachResponseLimit,             -- 0.00 (Decimal Value)
                                MYCO05 AS DataRestoration,                 -- Data Restoration Limit? = Y or N
                                MYENU5 AS DataRestorationLimit,            -- 0.00 (Decimal Value)
                                MYCO06 AS NetworkExtortion,                -- Network Extortion Limit? = Y or N
                                MYENU6 AS NetworkExtortionLimit,           -- 0.00 (Decimal Value)
                                MYCO07 AS FundsTransferFraud,              -- Funds Transfer Fraud Limit? = Y or N
                                MYENU7 AS FundsTransferFraudLimit,         -- 0.00 (Decimal Value)
                                MYCO08 AS SocialEngineeringFraud,          -- Social Engineering Fraud Limit? = Y or N
                                MYENU8 AS SocialEngineeringFraudLimit,     -- 0.00 (Decimal Value)
                                MYCO09 AS ReputationBasedIncomeLoss,       -- Reputation Based Income Loss? = Y or N
                                MYENU9 AS ReputationBasedIncomeLossAmount, -- 0.00 (Decimal Value)
                                MYC010 AS PCIDSSAccessment ,               -- PCI-DSS Assessment? = Y or N
                                MYENU0 AS PCIDSSAccessmentAmount           -- 0.00 (Decimal Value)
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON COMANU = M0MANU
                                                              AND COMASE = M0MASE
                                                              AND CORKRS = M0RKRS
                                                              AND COSDSQ = M0SDSQ
                                                              AND COCVSQ = M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ON M0EDSG = MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON COMANU = MAMANU AND COMASE = MAMASE
                                LEFT JOIN ( SELECT  RIGHT('000'
                                                          + CAST(b.NRNRSQ AS VARCHAR(3)),
                                                          3) NRNRSQ ,
                                                    SUBSTRING(b.NRNRNR, 5,
                                                              LEN(NRNRNR) - 4) NRNRNR
                                            FROM    SRC_GENIUS_DB.dbo.ZUMQDF00 a
                                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine b ON a.MQNRGU = b.NRNRGU
                                            WHERE   a.MQEDDC = 'CYBFLA'
                                          ) S ON MYCO06 = S.NRNRSQ
                                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = COMANU
                                                              + COMASE
                                                              + CORKRS
                                                              + COSDSQ
                                                              --+ COCVSQ --Kalido issue with Genius coverages not coming through so join at section level
                       WHERE    COCTCO = 'CYBA'
                                AND COALESCE(MYCO02, '') <> ''
                                AND COALESCE(MPD.BE_ID, 'X') <> 'X'
                     ),
			GENIUS_CYBB
                  AS ( SELECT  DISTINCT
                                MAPORF AS PolicyNumber ,
                              	MPD.MSTR_PLCY_2 BE_ID , -- use pol sect det BE_ID
                                MYCO01 AS ForensicAuditing,                -- Forensic Auditing? = Y or N
                                MYENU1 AS ForensicAuditinglimit,           -- 0.00 (Decimal Value)
                                MYCO02 AS TCPA,                             -- TCPA? = Y or N
                                MYENU2 AS TCPALimit,                       -- 0.00 (Decimal Value)
                                MYC103 AS DataPrivacyRegulation,            -- Data Privacy Regulation? = Y or N
                                MYENU3 AS DataPrivacyRegulationLimit,        -- 0.00 (Decimal Value)
                                MYCO04 AS LossMitigation,                   -- Loss Mitigation? = Y or N
                                MYENU4 AS LossMitigationLimit,              -- 0.00 (Decimal Value)
                                MYCO05 AS Regulatory,                       -- Regulatory? = Y or N
                                MYENU5 AS RegulatoryLimit,                  -- 0.00 (Decimal Value)
                                MYCO06 AS Bricking,                        -- Bricking? = Y or N
                                MYENU6 AS BrickingLimit,                   -- 0.00 (Decimal Value)
                                MYCO07 AS EmployedLawyers,                 -- Employed Lawyers? = Y or N
                                MYENU7 AS EmployedLawyersLimit,            -- 0.00 (Decimal Value)
                                MYCO08 AS ContingentBIPropertyDamage,      -- Contingent Business Interruption / Property Damage? = Y or N
                                MYENU8 AS ContingentBIPropertyDamageLimit  -- 0.00 (Decimal Value)
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON COMANU = M0MANU
                                                              AND COMASE = M0MASE
                                                              AND CORKRS = M0RKRS
                                                              AND COSDSQ = M0SDSQ
                                                              AND COCVSQ = M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ON M0EDSG = MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON COMANU = MAMANU AND COMASE = MAMASE
                                LEFT JOIN ( SELECT  RIGHT('000'
                                                          + CAST(b.NRNRSQ AS VARCHAR(3)),
                                                          3) NRNRSQ ,
                                                    SUBSTRING(b.NRNRNR, 5,
                                                              LEN(NRNRNR) - 4) NRNRNR
                                            FROM    SRC_GENIUS_DB.dbo.ZUMQDF00 a
                                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine b ON a.MQNRGU = b.NRNRGU
                                            WHERE   a.MQEDDC = 'CYBFLB'
                                          ) S ON MYCO06 = S.NRNRSQ
                                LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = COMANU
                                                              + COMASE
                                                              + CORKRS
                                                              + COSDSQ
                                                              --+ COCVSQ --Kalido issue with Genius coverages not coming through so join at section level
                       WHERE    COCTCO = 'CYBB'
                                AND COALESCE(MYCO02, '') <> ''
                                AND COALESCE(MPD.BE_ID, 'X') <> 'X'
                     ),
                GENIUS_POOLRE
                  AS ( SELECT  DISTINCT
                                MAPORF AS PolicyNumber ,
                                MPD.MSTR_PLCY_2 BE_ID , -- use pol sect det BE_ID
                                '' AS TerrorismComments ,
                                '' AS TerrorismArrangementKey ,
                                'PoolRE' AS TypeOfTerrorismArrangement ,
                                0 AS CorpRateChangePC ,
                                ZUMYDF00.MYENU1 PoolRePremiumZoneA ,
                                ZUMYDF00.MYENU2 PoolRePremiumZoneB ,
                                ZUMYDF00.MYENU3 PoolRePremiumZoneC ,
                                ZUMYDF00.MYENU4 PoolRePremiumZoneD ,
                                ZUMYDF00.MYENU5 PoolRePremiumBI ,
                                ZUMYDF00.MYENU6 PoolRePremiumTotal ,
                                ZUMYDF00.MYENU7 PoolRePremiumProfit
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON COMANU = M0MANU
                                                              AND COMASE = M0MASE
                                                              AND CORKRS = M0RKRS
                                                              AND COSDSQ = M0SDSQ
                                                              AND COCVSQ = M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ON M0EDSG = MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON COMANU = MAMANU
                                                              AND COMASE = MAMASE
                                LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON 1 = 1
                                                              AND policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT = COMANU
                                                              + COMASE
                                                              + CORKRS
                                                              + COSDSQ
                                                              --+ COCVSQ --Kalido issue with Genius coverages not coming through so join at section level
                       WHERE    COCTCO = 'PLRC'
                                AND ZUMYDF00.MYEDDC = 'POOLRE'
                                AND ( ZUMYDF00.MYENU1 <> 0
                                      OR ZUMYDF00.MYENU2 <> 0
                                      OR ZUMYDF00.MYENU3 <> 0
                                      OR ZUMYDF00.MYENU4 <> 0
                                      OR ZUMYDF00.MYENU5 <> 0
                                      OR ZUMYDF00.MYENU6 <> 0
                                      OR ZUMYDF00.MYENU7 <> 0
                                    )
                                AND COALESCE(MPD.BE_ID, 'X') <> 'X'
                     ),
                OB_CYBER
                  AS ( SELECT DISTINCT
                                p.sPolicyReference AS PolicyNumber ,
                                mpd.BE_ID AS BE_ID ,
                                cc.sCode AS CyberCoverageCode ,
                                cc.sDescription AS CyberCoverageDescription ,
                                sld.sCode AS SubLimitDescriptionCode ,
                                sld.sDescription AS SubLimitDescriptionDescription ,
                                ec.sCode AS ExclusionClauseCode ,
                                ec.sDescription AS ExclusionClauseDescription ,
                                ynCyberCoverageExplicitlyIncluded.sDescription AS CyberCoverageExplicitlyIncluded ,
                                dAWCybersubLimit AS AWCybersubLimit ,
                                ynSystemInterruptionIncluded.sDescription AS SystemInterruptionIncluded ,
                                ynContingentBIIncluded.sDescription AS ContingentBIIncluded ,
                                ynComputerSystemsNonPhysDamageIncluded.sDescription AS ComputerSystemsNonPhysDamageIncluded ,
                                ynWarExcluded.sDescription AS WarExcluded ,
                                ynNCBRExcluded.sDescription AS NCBRExcluded
                       FROM     SRC_LLOYDS_DB.dbo.Policy p
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON ps.lPolicyKey = p.lPolicyKey
                                                              AND p.lActivePolicyActivityKey = ps.lPolicyActivityKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfCyberCoverage cc ON ps.lCyberCoverageType = cc.lTypeOfCyberCoverageKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfExclusionClause ec ON ps.lExclusionClauseType = ec.lTypeOfExclusionClauseKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfSubLimitDescription sld ON ps.[lSubLimitDescription] = sld.lTypeOfSubLimitDescriptionKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynCyberCoverageExplicitlyIncluded ON ps.lCyberCoverageExplicitlyIncluded = ynCyberCoverageExplicitlyIncluded.lTypeOfYesNoKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynSystemInterruptionIncluded ON ps.lSystemInterruptionIncluded = ynSystemInterruptionIncluded.lTypeOfYesNoKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynContingentBIIncluded ON ps.lContingentBIIncluded = ynContingentBIIncluded.lTypeOfYesNoKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynComputerSystemsNonPhysDamageIncluded ON ps.lComputerSystemsNonPhysDamageIncluded = ynComputerSystemsNonPhysDamageIncluded.lTypeOfYesNoKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynWarExcluded ON ps.lWarExcluded = ynWarExcluded.lTypeOfYesNoKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfYesNo ynNCBRExcluded ON ps.lNCBRExcluded = ynNCBRExcluded.lTypeOfYesNoKey
                                LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON policy_source = 'OPENBOX'
                                                              AND ps.sSectionReference = mpd.SECT_TYPE COLLATE DATABASE_DEFAULT
                                                              AND mpd.BE_ID = mpd.MSTR_PLCY_CD_2 -- use pol sect det BE_ID
                       --SD-240795 Cyber Fields OpenBox flags fix ..Removed IS NULL condition for other fields
                       WHERE    --( lCyberCoverageType IS NOT NULL
                                  --OR lExclusionClauseType IS NOT NULL
                                  --OR lSubLimitDescription IS NOT NULL
                                --) AND
                                COALESCE(mpd.BE_ID, 'X') <> 'X'
                     ),
                OB_POOLRE
                  AS ( SELECT   p.sPolicyReference AS PolicyNumber ,
                                mpd.BE_ID AS BE_ID ,mpd.MSTR_PLCY_CD_1,mpd.MSTR_PLCY_CD_2,
                                ps.sTerrorismCOmments AS TerrorismComments ,
                                ps.lTerrorismArrangementKey AS TerrorismArrangementKey ,
                                ta.sTypeOfTerrorismArrangement AS TypeOfTerrorismArrangement ,
                                ps.dCorpRateChangePC AS CorpRateChangePC ,
                                ps.dPoolRePremiumZoneA AS PoolRePremiumZoneA ,
                                ps.dPoolRePremiumZoneB AS PoolRePremiumZoneB ,
                                ps.dPoolRePremiumZoneC AS PoolRePremiumZoneC ,
                                ps.dPoolRePremiumZoneD AS PoolRePremiumZoneD ,
                                ps.dPoolRePremiumBI AS PoolRePremiumBI ,
                                ps.dPoolRePremiumTotal AS PoolRePremiumTotal ,
                                ps.dPoolRePremiumProfit AS PoolRePremiumProfit
                       FROM     SRC_LLOYDS_DB.dbo.Policy p
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON p.lPolicyKey = pa.lPolicyKey
                                                              AND p.lActivePolicyActivityKey = pa.lPolicyActivityKey -- optionally restrict to active version 
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON pa.lPolicyKey = ps.lPolicyKey
                                                              AND pa.lPolicyActivityKey = ps.lPolicyActivityKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfTerrorismArrangement ta ON ta.lTypeOfTerrorismArrangementKey = ps.lTerrorismArrangementKey
                                LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON policy_source = 'OPENBOX'
                                                              AND ps.sSectionReference = mpd.SECT_TYPE COLLATE DATABASE_DEFAULT
                                                              AND mpd.BE_ID = mpd.MSTR_PLCY_CD_2 -- use pol sect det BE_ID
                       WHERE    COALESCE(mpd.BE_ID, 'X') <> 'X'
                     ),
				CTE_DragonPolicyData AS
				(
					SELECT att_plcy.PLCY_NBR, att_plcy.MSTR_PLCY_CD, st.POLICY_NUMBER, st.SUBID, st.CYBER_CVG_INCLUDED, st.CYBER_CVG_WAR_EXCLUDED, st.CYBER_CVG_NCBR_EXCLUDED
					FROM [AW_SRC].[darwin].[DW_POLICY_DATA] as st
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SUBID
					AND att_plcy.END_DATE = '12/31/9999'
					WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_DATA y
										WHERE st.SUBID = y.SUBID
									)
						AND att_plcy.PLCY_NBR IS NOT NULL
				)
				,CTE_DragonForeignCasualty AS
				(
					SELECT att_plcy.PLCY_NBR, st.SUBID, st.TRIA_ELIGIBLE
					FROM [AW_SRC].[darwin].[DW_POLICY_FOREIGN_CASUALTY] as st
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy
					ON att_plcy.DR_SUBMISSIONID = st.SUBID
					AND att_plcy.END_DATE = '12/31/9999'
					WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_FOREIGN_CASUALTY y
										WHERE st.SUBID = y.SUBID
									)
						AND att_plcy.PLCY_NBR IS NOT NULL
				)            
				INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS
                    ( PolicyNumber ,
                      BE_ID ,
                      CyberCoverageCode ,
                      CyberCoverageDescription ,
                      SubLimitDescriptionCode ,
                      SubLimitDescriptionDescription ,
                      ExclusionClauseCode ,
                      ExclusionClauseDescription ,
                      CyberCoverageExplicitlyIncluded ,
                      AWCybersubLimit ,
                      SystemInterruptionIncluded ,
                      ContingentBIIncluded ,
                      ComputerSystemsNonPhysDamageIncluded ,
                      WarExcluded ,
                      NCBRExcluded ,
                      TerrorismExcluded , -- EDW - 5787
					  BIIncluded, --<new fields CYBF SD-179825> 
					  BISecurityFailureLimit,
					  BISystemFailureLimit,
					  BIContigentSecurityFailureLimit,
					  BIContingentSystemFailureLimit,
					  BIWaitingHours, --</new fields CYBF>
                      TerrorismComments ,
                      TerrorismArrangementKey ,
                      TypeOfTerrorismArrangement ,
                      CorpRateChangePC ,
                      PoolRePremiumZoneA ,
                      PoolRePremiumZoneB ,
                      PoolRePremiumZoneC ,
                      PoolRePremiumZoneD ,
                      PoolRePremiumBI ,
                      PoolRePremiumTotal ,
                      PoolRePremiumProfit ,
					  NetworkSecurityLiability , --new fields CYBA SD-179825
					  NetworkSecurityLiabilityLimit ,
					  PrivacyLiability ,
					  PrivacyLiabilityLimit ,
					  MediaLiability ,
					  MediaLiabilityLimit ,
					  BreachResponse ,
					  BreachResponseLimit ,
					  DataRestoration ,
					  DataRestorationLimit ,
					  NetworkExtortion ,
					  NetworkExtortionLimit ,
					  FundsTransferFraud ,
					  FundsTransferFraudLimit ,
					  SocialEngineeringFraud ,
					  SocialEngineeringFraudLimit ,
					  ReputationBasedIncomeLoss ,
					  ReputationBasedIncomeLossAmount ,
					  PCIDSSAccessment ,
					  PCIDSSAccessmentAmount ,
					  ForensicAuditing , --new fields CYBB SD-179825
					  ForensicAuditinglimit ,
					  TCPA ,
					  TCPALimit ,
					  DataPrivacyRegulation ,
					  DataPrivacyRegulationLimit ,
					  LossMitigation ,
					  LossMitigationLimit ,
					  Regulatory ,
					  RegulatoryLimit ,
					  Bricking ,
					  BrickingLimit ,
					  EmployedLawyers ,
					  EmployedLawyersLimit ,
					  ContingentBIPropertyDamage ,
					  ContingentBIPropertyDamageLimit,
					  TriaEligible,
					  InsurancePoolClassClassificationCode,  -- SF-266
					  InsurancePoolClass  -- SF-266
			        )
                    SELECT  COALESCE(OB_CYBER.PolicyNumber,
                                     OB_POOLRE.PolicyNumber) AS PolicyNumber ,
                            COALESCE(OB_CYBER.BE_ID, OB_POOLRE.BE_ID) BE_ID ,
                            OB_CYBER.CyberCoverageCode ,
                            OB_CYBER.CyberCoverageDescription ,
                            OB_CYBER.SubLimitDescriptionCode ,
                            OB_CYBER.SubLimitDescriptionDescription ,
                            OB_CYBER.ExclusionClauseCode ,
                            OB_CYBER.ExclusionClauseDescription ,
                            OB_CYBER.CyberCoverageExplicitlyIncluded ,
                            OB_CYBER.AWCybersubLimit ,
                            OB_CYBER.SystemInterruptionIncluded ,
                            OB_CYBER.ContingentBIIncluded ,
                            OB_CYBER.ComputerSystemsNonPhysDamageIncluded ,
                            OB_CYBER.WarExcluded ,
                            OB_CYBER.NCBRExcluded ,
							'' AS TerrorismExcluded ,-- change EDW - 5787
							'' AS BIIncluded, --<new fields CYBF SD-179825>
							NULL AS BISecurityFailureLimit,
							NULL AS BISystemFailureLimit,
							NULL AS BIContigentSecurityFailureLimit,
							NULL AS BIContingentSystemFailureLimit,
							NULL AS BIWaitingHours, --</new fields CYBF>
                            OB_POOLRE.TerrorismComments ,
                            OB_POOLRE.TerrorismArrangementKey ,
                            OB_POOLRE.TypeOfTerrorismArrangement ,
                            OB_POOLRE.CorpRateChangePC ,
                            OB_POOLRE.PoolRePremiumZoneA ,
                            OB_POOLRE.PoolRePremiumZoneB ,
                            OB_POOLRE.PoolRePremiumZoneC ,
                            OB_POOLRE.PoolRePremiumZoneD ,
                            OB_POOLRE.PoolRePremiumBI ,
                            OB_POOLRE.PoolRePremiumTotal ,
                            OB_POOLRE.PoolRePremiumProfit ,
							'' AS NetworkSecurityLiability , --new fields CYBA SD-179825
							NULL AS NetworkSecurityLiabilityLimit ,
							'' AS PrivacyLiability ,
							NULL AS PrivacyLiabilityLimit ,
							'' AS MediaLiability ,
							NULL AS MediaLiabilityLimit ,
							'' AS BreachResponse ,
							NULL AS BreachResponseLimit ,
							'' AS DataRestoration ,
							NULL AS DataRestorationLimit ,
							'' AS NetworkExtortion ,
							NULL AS NetworkExtortionLimit ,
							'' AS FundsTransferFraud ,
							NULL AS FundsTransferFraudLimit ,
							'' AS SocialEngineeringFraud ,
							NULL AS SocialEngineeringFraudLimit ,
							'' AS ReputationBasedIncomeLoss ,
							NULL AS ReputationBasedIncomeLossAmount ,
							'' AS PCIDSSAccessment ,
							NULL AS PCIDSSAccessmentAmount ,
							'' AS ForensicAuditing , --new fields CYBB SD-179825
							NULL AS ForensicAuditinglimit ,
							'' AS TCPA ,
							NULL AS TCPALimit ,
							'' AS DataPrivacyRegulation ,
							NULL AS DataPrivacyRegulationLimit ,
							'' AS LossMitigation ,
							NULL AS LossMitigationLimit ,
							'' AS Regulatory ,
							NULL AS RegulatoryLimit ,
							'' AS Bricking ,
							NULL AS BrickingLimit ,
							'' AS EmployedLawyers ,
							NULL AS EmployedLawyersLimit ,
							'' AS ContingentBIPropertyDamage ,
							NULL AS ContingentBIPropertyDamageLimit,
							NULL AS TriaEligible,
							NULL AS InsurancePoolClassClassificationCode,  -- SF-266
							NULL AS InsurancePoolClass  -- SF-266
                    FROM    OB_CYBER
                            FULL OUTER JOIN OB_POOLRE ON OB_POOLRE.BE_ID = OB_CYBER.BE_ID
                    UNION ALL
                    SELECT  COALESCE(GENIUS_CYBER.PolicyNumber,
                                     GENIUS_POOLRE.PolicyNumber,
									 GENIUS_CYBA.PolicyNumber,
									 GENIUS_CYBB.PolicyNumber
									 ) AS PolicyNumber ,
                            COALESCE(GENIUS_CYBER.BE_ID, 
								GENIUS_POOLRE.BE_ID,
								GENIUS_CYBA.BE_ID, 
								GENIUS_CYBB.BE_ID
								) AS BE_ID ,
                            GENIUS_CYBER.CyberCoverageCode ,
                            GENIUS_CYBER.CyberCoverageDescription ,
                            GENIUS_CYBER.SubLimitDescriptionCode ,
                            GENIUS_CYBER.SubLimitDescriptionDescription ,
                            GENIUS_CYBER.ExclusionClauseCode ,
                            lkp.ExclusionClauseDescription COLLATE DATABASE_DEFAULT,
                            GENIUS_CYBER.CyberCoverageExplicitlyIncluded ,
                            GENIUS_CYBER.AWCybersubLimit ,
                            GENIUS_CYBER.SystemInterruptionIncluded ,
                            GENIUS_CYBER.ContingentBIIncluded ,
                            GENIUS_CYBER.ComputerSystemsNonPhysDamageIncluded ,
                            GENIUS_CYBER.WarExcluded ,
                            GENIUS_CYBER.NCBRExcluded ,
                            GENIUS_CYBER.TerrorismExcluded, -- change EDW - 5787
							GENIUS_CYBER.BIIncluded, --<new fields CYBF SD-179825> 
							GENIUS_CYBER.BISecurityFailureLimit,
							GENIUS_CYBER.BISystemFailureLimit,
							GENIUS_CYBER.BIContigentSecurityFailureLimit,
							GENIUS_CYBER.BIContingentSystemFailureLimit,
							GENIUS_CYBER.BIWaitingHours, --</new fields CYBF>
                            GENIUS_POOLRE.TerrorismComments ,
                            GENIUS_POOLRE.TerrorismArrangementKey ,
                            GENIUS_POOLRE.TypeOfTerrorismArrangement ,
                            GENIUS_POOLRE.CorpRateChangePC ,
                            GENIUS_POOLRE.PoolRePremiumZoneA ,
                            GENIUS_POOLRE.PoolRePremiumZoneB ,
                            GENIUS_POOLRE.PoolRePremiumZoneC ,
                            GENIUS_POOLRE.PoolRePremiumZoneD ,
                            GENIUS_POOLRE.PoolRePremiumBI ,
                            GENIUS_POOLRE.PoolRePremiumTotal ,
                            GENIUS_POOLRE.PoolRePremiumProfit ,
							GENIUS_CYBA.NetworkSecurityLiability , --new fields CYBA SD-179825
							GENIUS_CYBA.NetworkSecurityLiabilityLimit ,
							GENIUS_CYBA.PrivacyLiability ,
							GENIUS_CYBA.PrivacyLiabilityLimit ,
							GENIUS_CYBA.MediaLiability ,
							GENIUS_CYBA.MediaLiabilityLimit ,
							GENIUS_CYBA.BreachResponse ,
							GENIUS_CYBA.BreachResponseLimit ,
							GENIUS_CYBA.DataRestoration ,
							GENIUS_CYBA.DataRestorationLimit ,
							GENIUS_CYBA.NetworkExtortion ,
							GENIUS_CYBA.NetworkExtortionLimit ,
							GENIUS_CYBA.FundsTransferFraud ,
							GENIUS_CYBA.FundsTransferFraudLimit ,
							GENIUS_CYBA.SocialEngineeringFraud ,
							GENIUS_CYBA.SocialEngineeringFraudLimit ,
							GENIUS_CYBA.ReputationBasedIncomeLoss ,
							GENIUS_CYBA.ReputationBasedIncomeLossAmount ,
							GENIUS_CYBA.PCIDSSAccessment ,
							GENIUS_CYBA.PCIDSSAccessmentAmount ,
							GENIUS_CYBB.ForensicAuditing , --new fields CYBB SD-179825
							GENIUS_CYBB.ForensicAuditinglimit ,
							GENIUS_CYBB.TCPA ,
							GENIUS_CYBB.TCPALimit ,
							GENIUS_CYBB.DataPrivacyRegulation ,
							GENIUS_CYBB.DataPrivacyRegulationLimit ,
							GENIUS_CYBB.LossMitigation ,
							GENIUS_CYBB.LossMitigationLimit ,
							GENIUS_CYBB.Regulatory ,
							GENIUS_CYBB.RegulatoryLimit ,
							GENIUS_CYBB.Bricking ,
							GENIUS_CYBB.BrickingLimit ,
							GENIUS_CYBB.EmployedLawyers ,
							GENIUS_CYBB.EmployedLawyersLimit ,
							GENIUS_CYBB.ContingentBIPropertyDamage ,
							GENIUS_CYBB.ContingentBIPropertyDamageLimit,
							NULL AS TriaEligible,
							gipc.InsurancePoolClassClassificationCode,  -- SF-266
							gipc.InsurancePoolClass  -- SF-266
                    FROM    GENIUS_CYBER
                            FULL OUTER JOIN GENIUS_POOLRE ON GENIUS_CYBER.BE_ID = GENIUS_POOLRE.BE_ID
                            FULL OUTER JOIN GENIUS_CYBA ON COALESCE(GENIUS_CYBER.BE_ID, GENIUS_POOLRE.BE_ID)  = GENIUS_CYBA.BE_ID
                            FULL OUTER JOIN GENIUS_CYBB ON COALESCE(GENIUS_CYBER.BE_ID, GENIUS_POOLRE.BE_ID, GENIUS_CYBA.BE_ID) = GENIUS_CYBB.BE_ID

							FULL OUTER JOIN #GENIUS_InsurancePoolClass gipc ON COALESCE(GENIUS_CYBER.BE_ID, GENIUS_POOLRE.BE_ID, GENIUS_CYBA.BE_ID, GENIUS_CYBB.BE_ID) = gipc.BE_ID  -- SF-266

							LEFT OUTER JOIN dbo.LOOKUP_GENIUS_EXCLUSIONCLAUSE_DESCRIPTION AS lkp
								ON GENIUS_CYBER.ExclusionClauseCode = lkp.ExclusionClauseCode COLLATE SQL_Latin1_General_CP1_CI_AS
					UNION ALL
                    SELECT  pol.POLICY_NUMBER COLLATE DATABASE_DEFAULT AS PolicyNumber  ,
                            mpd.BE_ID AS BE_ID,
                            NULL AS CyberCoverageCode ,
                            NULL AS CyberCoverageDescription ,
                            NULL AS SubLimitDescriptionCode ,
                            NULL AS SubLimitDescriptionDescription ,
                            NULL AS ExclusionClauseCode ,
                            NULL AS ExclusionClauseDescription ,
                            LEFT(pol.CYBER_CVG_INCLUDED, 10) AS CyberCoverageExplicitlyIncluded ,
                            NULL AS AWCybersubLimit ,
                            NULL AS SystemInterruptionIncluded ,
                            NULL AS ContingentBIIncluded ,
                            NULL AS ComputerSystemsNonPhysDamageIncluded ,
                            LEFT(pol.CYBER_CVG_WAR_EXCLUDED, 10) AS WarExcluded ,
                            LEFT(pol.CYBER_CVG_NCBR_EXCLUDED, 10) AS NCBRExcluded ,
							'' AS TerrorismExcluded ,
							'' AS BIIncluded, 
							NULL AS BISecurityFailureLimit,
							NULL AS BISystemFailureLimit,
							NULL AS BIContigentSecurityFailureLimit,
							NULL AS BIContingentSystemFailureLimit,
							NULL AS BIWaitingHours,
                            NULL AS TerrorismComments ,
                            NULL AS TerrorismArrangementKey ,
                            NULL AS TypeOfTerrorismArrangement ,
                            NULL AS CorpRateChangePC ,
                            NULL AS PoolRePremiumZoneA ,
                            NULL AS PoolRePremiumZoneB ,
                            NULL AS PoolRePremiumZoneC ,
                            NULL AS PoolRePremiumZoneD ,
                            NULL AS PoolRePremiumBI ,
                            NULL AS PoolRePremiumTotal ,
                            NULL AS PoolRePremiumProfit ,
							'' AS NetworkSecurityLiability ,
							NULL AS NetworkSecurityLiabilityLimit ,
							'' AS PrivacyLiability ,
							NULL AS PrivacyLiabilityLimit ,
							'' AS MediaLiability ,
							NULL AS MediaLiabilityLimit ,
							'' AS BreachResponse ,
							NULL AS BreachResponseLimit ,
							'' AS DataRestoration ,
							NULL AS DataRestorationLimit ,
							'' AS NetworkExtortion ,
							NULL AS NetworkExtortionLimit ,
							'' AS FundsTransferFraud ,
							NULL AS FundsTransferFraudLimit ,
							'' AS SocialEngineeringFraud ,
							NULL AS SocialEngineeringFraudLimit ,
							'' AS ReputationBasedIncomeLoss ,
							NULL AS ReputationBasedIncomeLossAmount ,
							'' AS PCIDSSAccessment ,
							NULL AS PCIDSSAccessmentAmount ,
							'' AS ForensicAuditing ,
							NULL AS ForensicAuditinglimit ,
							'' AS TCPA ,
							NULL AS TCPALimit ,
							'' AS DataPrivacyRegulation ,
							NULL AS DataPrivacyRegulationLimit ,
							'' AS LossMitigation ,
							NULL AS LossMitigationLimit ,
							'' AS Regulatory ,
							NULL AS RegulatoryLimit ,
							'' AS Bricking ,
							NULL AS BrickingLimit ,
							'' AS EmployedLawyers ,
							NULL AS EmployedLawyersLimit ,
							'' AS ContingentBIPropertyDamage ,
							NULL AS ContingentBIPropertyDamageLimit,
							fgn.TRIA_ELIGIBLE AS TriaEligible,
							NULL AS InsurancePoolClassClassificationCode,  -- SF-266
							NULL AS InsurancePoolClass  -- SF-266
					FROM CTE_DragonPolicyData AS pol
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd
					ON mpd.BE_ID = pol.MSTR_PLCY_CD
					LEFT JOIN CTE_DragonForeignCasualty AS fgn
					ON pol.PLCY_NBR = fgn.PLCY_NBR
                    option (force order)
				;


		/*Update etl_controller:*/

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

