-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadPolicyContract


CREATE PROCEDURE [amlg].[spLoadPolicyContract]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@vchJurisdictionCode VARCHAR(255)
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2019-10-31  Colin Daley			EDW-3178 - Add Master Policy Type 
	**		2021-07-16	Colin Daley			SD-159691: Changing merge to only compare destination iscurrent = 1 records with source. 
	**										Records were dropped if the src_code match was made on an iscurrent = 0 record.
	**		2021-12-15  Colin Daley			SD-175410 exclude new MINIMUM CEDED NET PREMIUM source
	**		2023-06-25  Colin Daley			SD-243851 breakout first CTEs into separate queries. Map input params to local params - good practice to avoid parameter sniffing.
	******************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,
		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50),
		@intAuditKeyLocal INT,
		@vchJurisdictionCodeLocal VARCHAR(255);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd,
		@intAuditKeyLocal = @intAuditKey,
		@vchJurisdictionCodeLocal = @vchJurisdictionCode

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		/*
		source tables can have duplicates in for the "unique" key so a record is chosen at random
		*/

		TRUNCATE TABLE [tmpdb].[PolicyContractSource]
		
		IF OBJECT_ID('tempdb..#src') IS NOT NULL DROP TABLE #src;
		IF OBJECT_ID('tempdb..#src_rank') IS NOT NULL DROP TABLE #src_rank;
		IF OBJECT_ID('tempdb..#valid_plcy_nbr') IS NOT NULL DROP TABLE #valid_plcy_nbr;
		IF OBJECT_ID('tempdb..#valid_contract_nbr') IS NOT NULL DROP TABLE #valid_contract_nbr;
		IF OBJECT_ID('tempdb..#lookup_binder') IS NOT NULL DROP TABLE #lookup_binder;

			SELECT [PLCY_NBR] 
			INTO #valid_plcy_nbr
			FROM (
				SELECT	DISTINCT mp.[PLCY_NBR]
				FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] uw
				JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON uw.[DIRECT_MSTR_PLCY_OID] = mp.[BE_ID]
				JOIN	[amlg].[dimLedger] ldg ON uw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCodeLocal
				WHERE   uw.source_key <> 16 -- SD-175410
				UNION
				SELECT	DISTINCT mp.[PLCY_NBR]
				FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_CLAIM] clm
				JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON clm.[DIRECT_MSTR_PLCY_OID] = mp.[BE_ID]
				JOIN	[amlg].[dimLedger] ldg ON clm.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCodeLocal
				) valid_plcy_nbr
			
			SELECT	DISTINCT [uw].[CONTRACT_NBR]
			INTO	#valid_contract_nbr
			FROM	[EDW_PREPROD].[dbo].[RS_TIRS_UNDERWRITING] uw
			JOIN	[amlg].[dimLedger] ldg ON uw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCodeLocal
		 	 
			SELECT plcy.policynumber, plcy.policytype,
					-- If the master policy of a policy cannot be found, then it is Open Market 
					CASE WHEN mstrplcy.policynumber IS NULL AND plcy.PolicyStatus <> 'Uncoded' THEN 'Open Market' 
					-- If record is a masterpolicy then make masterpolicytype = policytype
						 WHEN mstrplcy.policytype IS NULL THEN plcy.policytype
						 ELSE mstrplcy.policytype
					END AS MasterPolicyType
			INTO #lookup_binder
			FROM [EDW_PREPROD].dbo.[LOOKUP_BINDER] plcy 
			LEFT JOIN [EDW_PREPROD].dbo.[LOOKUP_BINDER] mstrplcy ON plcy.masterpolicy = mstrplcy.policynumber  

			SELECT * 
			INTO #src
			FROM (
				SELECT 
					mp.BE_ID COLLATE DATABASE_DEFAULT [src_Code],
					CONVERT(VARCHAR(255), mp.PLCY_NBR) COLLATE DATABASE_DEFAULT  [PolicyNumber],
					CONVERT(VARCHAR(255), CASE WHEN ap.POLICY_SOURCE = 'OPENBOX' THEN mp.SECT_TYPE ELSE mp.PLCY_SECT END) COLLATE DATABASE_DEFAULT [SectionReference],
					CONVERT(VARCHAR(255), ap.POLICY_SOURCE) COLLATE DATABASE_DEFAULT [PolicySource],
					CONVERT(VARCHAR(255), mp.UW__1) COLLATE DATABASE_DEFAULT [UnderwritingYear],
					CONVERT(VARCHAR(255), mp.PLCY_TYPE_CD) COLLATE DATABASE_DEFAULT [PolicyTypeCode],
					CONVERT(VARCHAR(255), mp.PLCY_TYPE_NAME) COLLATE DATABASE_DEFAULT [PolicyTypeName],
					CONVERT(VARCHAR(255), mp.REASSRD_NAME) COLLATE DATABASE_DEFAULT [ReassuredName],
					CONVERT(VARCHAR(255), mp.ASSRD_LEGAL_NM ) COLLATE DATABASE_DEFAULT [AssuredCompany],
					CONVERT(VARCHAR(255), mp.ASSRD_CTRY ) COLLATE DATABASE_DEFAULT [AssuredLocation],
					CONVERT(VARCHAR(255), mp.RISK_LOC_CTRY_NAME ) COLLATE DATABASE_DEFAULT [RiskLocation],
					CONVERT(VARCHAR(255), ISNULL(mp.BRKR_LEGAL_NM, 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerCompany],
					CONVERT(VARCHAR(255), ISNULL(mp.[BRKR_CD], 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerCode],
					CONVERT(VARCHAR(255), ISNULL(mp.[BRKRGRP_NAME], 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerGroup],
					CONVERT(VARCHAR(255), mp.PLCY_STAT_NAME) COLLATE DATABASE_DEFAULT [PolicyStatus],
					CONVERT(VARCHAR(255), mp.[SECT_STAT]) COLLATE DATABASE_DEFAULT [SectionStatus],
					CONVERT(DATETIME, ISNULL(CASE WHEN ISNULL(mp.BOUND_DT, '1900-01-01') = '1900-01-01' THEN mp.WRTTN_DT ELSE mp.BOUND_DT END, '1753-01-01')) [ActiveDate],
					CONVERT(DATETIME, ISNULL(mp.INCEPT__1, '1753-01-01')) [InceptionDate],
					CONVERT(DATETIME, ISNULL(mp.EXP__1, '1753-01-01')) [ExpiryDate],
					ISNULL(DATEDIFF(day, mp.INCEPT__1, mp.EXP__1), 0) [CoverageLength],
					CASE WHEN mp.MSTR_PLCY = mp.BE_ID THEN 1 ELSE 0 END [MasterPolicy],
					CONVERT(VARCHAR(255), ISNULL(mp.PLCY_COV_TYPE_NAME, 'Uncoded')) COLLATE DATABASE_DEFAULT [CoverageType],
					CASE WHEN [binder].[policynumber] IS NOT NULL THEN 'Y' ELSE 'N' END AS [BinderFlag],
					CONVERT(VARCHAR(255), ISNULL([binder].[policytype] COLLATE DATABASE_DEFAULT, 'Open Market')) [AgreementType],
					/*** EDW-3178 - Add Master Policy Type ***/
					CONVERT(VARCHAR(255), ISNULL([binder].[masterpolicytype] COLLATE DATABASE_DEFAULT, 'Open Market')) [MasterAgreementType]
				FROM [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp
				JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ap ON ap.[MSTR_PLCY_CD] = mp.[MSTR_PLCY_CD]
				LEFT JOIN #lookup_binder binder ON mp.[PLCY_NBR] = [binder].[policynumber]
				JOIN #valid_plcy_nbr ON mp.[PLCY_NBR] = #valid_plcy_nbr.[PLCY_NBR]
				WHERE NOT mp.BE_ID = '-9999'
				UNION ALL
				SELECT mc.BE_ID COLLATE DATABASE_DEFAULT [src_Code],
					CONVERT(VARCHAR(255), ISNULL(mc.CONTRACT_REFERENCE, mc.CONTRACT_NBR)) COLLATE DATABASE_DEFAULT [PolicyNumber],
					CONVERT(VARCHAR(255), ISNULL(mc.CONTRACT_REFERENCE, mc.CONTRACT_NBR)) COLLATE DATABASE_DEFAULT [SectionReference],
					CONVERT(VARCHAR(255), mc.[PLCY_SRC]) COLLATE DATABASE_DEFAULT [PolicySource],
					CONVERT(VARCHAR(255), mc.UNDERWRITING_YEAR) COLLATE DATABASE_DEFAULT [UnderwritingYear],
					CONVERT(VARCHAR(255), ISNULL([openbox].[PolicyTypeCode],mc.[CNTRCT_TYP_CD])) COLLATE DATABASE_DEFAULT [PolicyTypeCode],
					CONVERT(VARCHAR(255), ISNULL([openbox].[PolicyTypeName],mc.[CNTRCT_TYP_NAME])) COLLATE DATABASE_DEFAULT [PolicyTypeName],
					CONVERT(VARCHAR(255), 'No retrocession details') COLLATE DATABASE_DEFAULT [ReassuredName],
					CONVERT(VARCHAR(255), mc.CEDNG_COMPANY_NAME) COLLATE DATABASE_DEFAULT [AssuredCompany],
					CONVERT(VARCHAR(255), mc.CEDING_COUNTRY) COLLATE DATABASE_DEFAULT [AssuredLocation],
					CONVERT(VARCHAR(255), mc.EXPOS_TERR_NAME) COLLATE DATABASE_DEFAULT [RiskLocation],
					CONVERT(VARCHAR(255), ISNULL(mc.BRKR_COMPANY_NAME, 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerCompany],
					CONVERT(VARCHAR(255), ISNULL(mc.[BRKR_COMPANY_CD], 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerCode],
					CONVERT(VARCHAR(255), ISNULL(mc.[BRKR_PARENT_COMP_NAME], 'Uncoded')) COLLATE DATABASE_DEFAULT [BrokerGroup],
					CONVERT(VARCHAR(255), mc.CNTRCT_STATUS_NAME COLLATE DATABASE_DEFAULT) [PolicyStatus],
					CONVERT(VARCHAR(255), CASE WHEN ISNULL(mc.[SECTION_STATUS], 'Not classified at this level') = 'Not classified at this level' THEN mc.CNTRCT_STATUS_NAME ELSE mc.[SECTION_STATUS] END) COLLATE DATABASE_DEFAULT [SectionStatus],
					CONVERT(DATETIME, ISNULL((SUBSTRING(mc.[CRTD], LEN(mc.[CRTD]) - 3,4) + '-' + SUBSTRING(mc.[CRTD],1,2) + '-' + SUBSTRING(mc.[CRTD], 4, 2)), '1753-01-01')) [ActiveDate],
					CONVERT(DATETIME, ISNULL(mc.EFF_DT, '1753-01-01'))  [InceptionDate],
					CONVERT(DATETIME, ISNULL(mc.EXP_DT, '1753-01-01')) [ExpiryDate],
					ISNULL(DATEDIFF(day,  mc.EFF_DT, mc.EXP_DT), 0) [CoverageLength],
					CASE WHEN mc.CNTRCT_SEC = '$NOOID' THEN 1 ELSE 0 END AS MasterPolicy,
					CONVERT(VARCHAR(255), ISNULL(mc.RI_COV_NAME, 'Uncoded')) COLLATE DATABASE_DEFAULT [CoverageType],
					'N' AS BinderFlag,
					CONVERT(VARCHAR(255), 'Open Market') [AgreementType],
					/*** EDW-3178 - Add Master Policy Type ***/
					CONVERT(VARCHAR(255), 'Open Market') [MasterAgreementType]
				FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW mc
				LEFT JOIN [EDW_PREPROD].dbo.[LOOKUP_LLOYDS_OPENBOX] openbox ON CASE WHEN ISNULL(mc.CONTRACT_REFERENCE,'') = '' THEN mc.CONTRACT_nbr ELSE mc.CONTRACT_REFERENCE END = [openbox].[PolicyNumber]
				JOIN #valid_contract_nbr ON mc.CONTRACT_NBR = #valid_contract_nbr.CONTRACT_NBR
				WHERE NOT mc.BE_ID = '-9999'		
				) mpd_src ;


		 SELECT *,ROW_NUMBER() OVER (PARTITION BY [src_Code] ORDER BY [src_Code]) AS rowNum 
		 INTO #src_rank
		 FROM #src
		 
		INSERT INTO [tmpdb].[PolicyContractSource]
		(
			src_Code,
			PolicyNumber,
			SectionReference,
			PolicySource,
			UnderwritingYear,
			PolicyTypeCode,
			PolicyTypeName,
			ReassuredName,
			AssuredCompany,
			AssuredLocation,
			RiskLocation,
			BrokerCompany,
			BrokerCode,
			BrokerGroup,
			PolicyStatus,
			SectionStatus,
			ActiveDate,
			InceptionDate,
			ExpiryDate,
			CoverageLength,
			MasterPolicy,
			CoverageType,
			BinderFlag,
			AgreementType,
			MasterAgreementType,
			rowNum
		)
		SELECT * 
		FROM #src_rank 
		WHERE [rowNum] = 1 -- get rid of dupes

		/*
		 *	Use temporary table to get around issue with MERGE and foreign keys. Helps with performance also
		 *	The target table 'amlg.dimPolicyContract' of the INSERT statement cannot be on either side of a (primary key, foreign key) relationship when the FROM clause contains a nested INSERT, UPDATE, DELETE, or MERGE statement. 
		 *	http://stackoverflow.com/questions/2642504/scd2-merge-statement-sql-server
		 */
 
		TRUNCATE TABLE [tmpdb].[PolicyContract]

		INSERT INTO [tmpdb].[PolicyContract]
			(
				[InsertAuditKey],
				[IsCurrent],
				[src_Code],
				[OrganisationKey],
				[PolicyNumber],
				[SectionReference],
				[PolicySource],
				[UnderwritingYearKey],
				[PolicyTypeCode],
				[PolicyTypeName],
				[ReassuredName],
				[AssuredCompany],
				[AssuredLocationKey],
				[RiskLocationKey],
				[BrokerGroup],
				[BrokerCompany],
				[BrokerCode],
				[PolicyStatus],
				[SectionStatus],
				[IsActiveSectionStatus],
				[ActiveDate],
				[InceptionDate],
				[ExpiryDate],
				[CoverageLength],
				[MasterPolicy],
				[CoverageType],
				[BinderFlag],
				[AgreementType],
				MasterAgreementType,
				[HashValue]
			)
		SELECT	@intAuditKeyLocal [InsertAuditKey],
				src.[IsCurrent],
				src.[src_Code],
				src.[OrganisationKey],
				src.[PolicyNumber],
				src.[SectionReference],
				src.[PolicySource],
				src.[UnderwritingYearKey],
				src.[PolicyTypeCode],
				src.[PolicyTypeName],
				src.[ReassuredName],
				src.[AssuredCompany],
				src.[AssuredLocationKey],
				src.[RiskLocationKey],
				src.[BrokerGroup],
				src.[BrokerCompany],
				src.[BrokerCode],
				src.[PolicyStatus],
				src.[SectionStatus],
				src.[IsActiveSectionStatus],
				src.[ActiveDate],
				src.[InceptionDate],
				src.[ExpiryDate],
				src.[CoverageLength],
				src.[MasterPolicy],
				src.[CoverageType],
				src.[BinderFlag],
				src.[AgreementType],
				src.MasterAgreementType,
				src.[HashValue]
		FROM
		(
		MERGE [amlg].[dimPolicyContract] trg
		USING
		(
			SELECT	CONVERT(BIT, 1) [IsCurrent],
					stg.[src_Code],
					ISNULL(org.[OrganisationKey], -1) [OrganisationKey],
					stg.[PolicyNumber],
					stg.[SectionReference],
					stg.[PolicySource],
					stg.[UnderwritingYear] [UnderwritingYearKey],
					stg.[PolicyTypeCode],
					stg.[PolicyTypeName],
					stg.[ReassuredName],
					stg.[AssuredCompany],
					ISNULL(asdl.[LocationKey], -1) [AssuredLocationKey],
					ISNULL(rskl.[LocationKey], -1) [RiskLocationKey],
					stg.[BrokerGroup],
					stg.[BrokerCompany],
					stg.[BrokerCode],
					stg.[PolicyStatus],
					stg.[SectionStatus],
					CASE WHEN ass.[Code] IS NULL THEN 0 ELSE 1 END [IsActiveSectionStatus],
					stg.[ActiveDate],
					stg.[InceptionDate],
					stg.[ExpiryDate],
					stg.[CoverageLength],
					stg.[MasterPolicy],
					stg.[CoverageType],
					stg.[BinderFlag],
					stg.[AgreementType],
					stg.[MasterAgreementType],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							ISNULL(stg.[src_Code], '') + '|' +
							CONVERT(VARCHAR(255), ISNULL(org.[OrganisationKey], -1)) + '|' +
							ISNULL(stg.[PolicyNumber], '') + '|' +
							ISNULL(stg.[SectionReference], '') + '|' +
							ISNULL(stg.[PolicySource], '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[UnderwritingYear]), '') + '|' +
							ISNULL(stg.[ReassuredName], '') + '|' +
							ISNULL(stg.[PolicyTypeCode], '') + '|' +
							ISNULL(stg.[PolicyTypeName], '') + '|' +
							ISNULL(stg.[AssuredCompany], '') + '|' +
							CONVERT(VARCHAR(255), ISNULL(asdl.[LocationKey], -1)) + '|' + 
							CONVERT(VARCHAR(255), ISNULL(rskl.[LocationKey], -1)) + '|' +
							ISNULL(stg.[BrokerGroup], '') + '|' +
							ISNULL(stg.[BrokerCompany], '') + '|' +
							ISNULL(stg.[BrokerCode], '') + '|' +
							ISNULL(stg.[PolicyStatus], '') + '|' +
							ISNULL(stg.[SectionStatus], '') + '|' +
							CONVERT(VARCHAR(255), CASE WHEN ass.[Code] IS NULL THEN 0 ELSE 1 END) + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[ActiveDate], 112), '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[InceptionDate], 112), '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[ExpiryDate], 112), '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[MasterPolicy]), '') + '|' +
							ISNULL(stg.[CoverageType], '')  + '|' +
							ISNULL(stg.[BinderFlag], '') + '|' +
							ISNULL(stg.[AgreementType], '')	+ '|' +	
							ISNULL(stg.MasterAgreementType, '')
								)) [HashValue]
			FROM
			[tmpdb].[PolicyContractSource] stg
			JOIN [amlg].[vwPolicyContractOrganisation] pco ON stg.[src_Code] = pco.[src_Code]
			LEFT JOIN [amlg].[dimOrganisation] org ON	org.[HashValue] = pco.[HashValue]
			LEFT JOIN [amlg].[dimLocation] asdl	ON asdl.[Location] = stg.[AssuredLocation] AND asdl.[IsCurrent] = 1
			LEFT JOIN [amlg].[dimLocation] rskl	ON rskl.[Location] = stg.[RiskLocation] AND rskl.[IsCurrent] = 1
			LEFT JOIN [MDS].[mdm].[Lists] ass	ON CONVERT(VARCHAR(255), ass.[Code] COLLATE DATABASE_DEFAULT) = stg.[SectionStatus] AND ass.[Name] = 'Active Section Status'
		) src
		ON  trg.[src_Code] = src.[src_Code]	 AND trg.IsCurrent = 1
		WHEN NOT MATCHED BY TARGET		
					THEN  
						INSERT  (
							[InsertAuditKey],
							[IsCurrent],
							[src_Code],
							[OrganisationKey],
							[PolicyNumber],
							[SectionReference],
							[PolicySource],
							[UnderwritingYearKey],
							[PolicyTypeCode],
							[PolicyTypeName],
							[ReassuredName],
							[AssuredCompany],
							[AssuredLocationKey],
							[RiskLocationKey],
							[BrokerGroup],
							[BrokerCompany],
							[BrokerCode],
							[PolicyStatus],
							[SectionStatus],
							[IsActiveSectionStatus],
							[ActiveDate],
							[InceptionDate],
							[ExpiryDate],
							[CoverageLength],
							[MasterPolicy],
							[CoverageType],
							[BinderFlag],
							[AgreementType],
							MasterAgreementType,
							[HashValue]
						) VALUES ( 
							@intAuditKeyLocal,
							src.[IsCurrent],
							src.[src_Code],
							src.[OrganisationKey],
							src.[PolicyNumber],
							src.[SectionReference],
							src.[PolicySource],
							src.[UnderwritingYearKey],
							src.[PolicyTypeCode],
							src.[PolicyTypeName],
							src.[ReassuredName],
							src.[AssuredCompany],
							src.[AssuredLocationKey],
							src.[RiskLocationKey],
							src.[BrokerGroup],
							src.[BrokerCompany],
							src.[BrokerCode],
							src.[PolicyStatus],
							src.[SectionStatus],
							src.[IsActiveSectionStatus],
							src.[ActiveDate],
							src.[InceptionDate],
							src.[ExpiryDate],
							src.[CoverageLength],
							src.[MasterPolicy],
							src.[CoverageType],
							src.[BinderFlag],
							src.[AgreementType],
							src.MasterAgreementType,
							src.[HashValue]
						)
				WHEN NOT MATCHED BY SOURCE
					AND (trg.[OrganisationKey] IN 
							(	SELECT	[OrganisationKey] 
								FROM	[amlg].[Organisation] org
								JOIN	[amlg].[dimJurisdiction] jur ON org.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.JurisdictionCode = @vchJurisdictionCodeLocal
							)
						)
					AND trg.[IsCurrent] = 1
					THEN  
						UPDATE	SET						-- These are records we are expiring because the record is no longer found in source query
								trg.UpdateAuditKey = @intAuditKeyLocal,
								trg.IsCurrent = 0	
				WHEN MATCHED 
					AND (trg.[HashValue] != src.[HashValue])
					THEN 
					  UPDATE  SET						-- These are records we are expiring because the hash value has changed
								trg.UpdateAuditKey = @intAuditKeyLocal,
								trg.IsCurrent = 0	

				OUTPUT									-- We push out source fields for new reocrds for those we expired and the UPDATE record (below) get inserted.
					$Action Action_Out,
							@intAuditKeyLocal [InsertAuditKey],
							src.[IsCurrent],
							src.[src_Code],
							src.[OrganisationKey],
							src.[PolicyNumber],
							src.[SectionReference],
							src.[PolicySource],
							src.[UnderwritingYearKey],
							src.[PolicyTypeCode],
							src.[PolicyTypeName],
							src.[ReassuredName],
							src.[AssuredCompany],
							src.[AssuredLocationKey],
							src.[RiskLocationKey],
							src.[BrokerGroup],
							src.[BrokerCompany],
							src.[BrokerCode],
							src.[PolicyStatus],
							src.[SectionStatus],
							src.[IsActiveSectionStatus],
							src.[ActiveDate],
							src.[InceptionDate],
							src.[ExpiryDate],
							src.[CoverageLength],
							src.[MasterPolicy],
							src.[CoverageType],
							src.[BinderFlag],
							src.[AgreementType],
							src.MasterAgreementType,
							src.[HashValue]

			) AS src
			WHERE   src.Action_Out = 'UPDATE'	
			AND NOT	src.[src_Code] IS NULL --Exclude NOT MATCHED BY SOURCE


		INSERT INTO [amlg].[dimPolicyContract] 
			(
				[InsertAuditKey],
				[IsCurrent],
				[src_Code],
				[OrganisationKey],
				[PolicyNumber],
				[SectionReference],
				[PolicySource],
				[UnderwritingYearKey],
				[PolicyTypeCode],
				[PolicyTypeName],
				[ReassuredName],
				[AssuredCompany],
				[AssuredLocationKey],
				[RiskLocationKey],
				[BrokerGroup],
				[BrokerCompany],
				[BrokerCode],
				[PolicyStatus],
				[SectionStatus],
				[IsActiveSectionStatus],
				[ActiveDate],
				[InceptionDate],
				[ExpiryDate],
				[CoverageLength],
				[MasterPolicy],
				[CoverageType],
				[BinderFlag],
				[AgreementType],
				MasterAgreementType,
				[HashValue]
			)
		SELECT	src.[InsertAuditKey],
				src.[IsCurrent],
				src.[src_Code],
				src.[OrganisationKey],
				src.[PolicyNumber],
				src.[SectionReference],
				src.[PolicySource],
				src.[UnderwritingYearKey],
				src.[PolicyTypeCode],
				src.[PolicyTypeName],
				src.[ReassuredName],
				src.[AssuredCompany],
				src.[AssuredLocationKey],
				src.[RiskLocationKey],
				src.[BrokerGroup],
				src.[BrokerCompany],
				src.[BrokerCode],
				src.[PolicyStatus],
				src.[SectionStatus],
				src.[IsActiveSectionStatus],
				src.[ActiveDate],
				src.[InceptionDate],
				src.[ExpiryDate],
				src.[CoverageLength],
				src.[MasterPolicy],
				src.[CoverageType],
				src.[BinderFlag],
				src.[AgreementType],
				src.MasterAgreementType,
				src.[HashValue]  
		FROM	[tmpdb].[PolicyContract] src
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
		--No wish to track history on Type 1 attributes

		UPDATE 	pc
		SET		[IsSubjectToFSCS] = CASE WHEN fscs.[Code] IS NULL THEN 0 ELSE 1 END
		FROM	[amlg].[dimPolicyContract] pc
		LEFT JOIN [MDS].[mdm].[FSCS_Policies] fscs ON fscs.[Code] COLLATE DATABASE_DEFAULT = pc.[PolicyNumber]
		WHERE NOT [IsSubjectToFSCS] = CASE WHEN fscs.[Code] IS NULL THEN 0 ELSE 1 END

		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCodeLocal			
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCodeLocal
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	
