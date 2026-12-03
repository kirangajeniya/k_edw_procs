-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadBrdgeRiskSplit


CREATE PROCEDURE [amlg].[spLoadBrdgeRiskSplit]
	(
		@intAuditKey INT,
		@vchJurisdictionCode VARCHAR(255),	
		@bitMaintainHistory BIT = 1
	)
AS

	/**********************************************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2020-12-03  Colin Daley			Updating solvency country definition to match IBNR and Earnings
	**********************************************************************************************************/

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
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		IF @vchJurisdictionCode = 'Lloyds'
		BEGIN

			IF OBJECT_ID('tempdb..#splits') IS NOT NULL
				DROP TABLE #splits

			/*
			For some reason its much faster to union the two statements than to do a single
			join on [pc].[PolicyNumber] = [a].[policynumber] COLLATE DATABASE_DEFAULT OR pc.[SectionReference] = [a].[policynumber] COLLATE DATABASE_DEFAULT
			*/

			CREATE TABLE #splits(
				[PolicyContractKey] [int] NOT NULL,
				[RiskCodeKey] [smallint] NOT NULL,
				[RiskCodeSplitPercentage] [decimal](18, 8) NOT NULL,
				[SourceRiskCodeSplitPercentage] [decimal](18, 8) NOT NULL,
				[riskcode] [varchar](5) NULL,
				[PolicyTypeCode] [varchar](255) NULL,
				[SolvencyClassKey] [int] NOT NULL,
				[SolvencyLocationKey]  [int] NOT NULL,
			) ON [PRIMARY]


			;WITH total
			AS
			(
			SELECT [policynumber], SUM([riskcodesplitpc]) totalSplit
			FROM [EDW_PREPROD].[lloyds].[TBL_LLYDS_RISKSPLITS]
			GROUP BY [policynumber]
			)
			INSERT INTO [#splits]
			(
				[PolicyContractKey],
				[RiskCodeKey],
				[RiskCodeSplitPercentage],
				[SourceRiskCodeSplitPercentage],
				[riskcode],
				[PolicyTypeCode],
				[SolvencyClassKey],
				[SolvencyLocationKey]
			)
			SELECT * 
			FROM 
			(
			SELECT [PolicyContractKey] = [pc].[PolicyContractKey],
				   [RiskCodeKey] = ISNULL([rc].[RiskCodeKey],-1),
				   [RiskCodeSplitPercentage] = CONVERT(DECIMAL(18,8) ,[a].[riskcodesplitpc] / totalSplit),
				   [SourceRiskCodeSplitPercentage] = CONVERT( DECIMAL(18,8) , [a].[riskcodesplitpc] / 100),
				   ISNULL([a].[riskcode],'') [riskcode],
				   ISNULL(pc.[PolicyTypeCode],'') [PolicyTypeCode],
				   -1 AS SolvencyClassKey, -- updated below
				   -1 AS SolvencyCountryKey  -- updated below
			FROM [EDW_PREPROD].[lloyds].[TBL_LLYDS_RISKSPLITS] a 
				JOIN [total] b
				ON [b].[policynumber] = [a].[policynumber]
				JOIN [amlg].[PolicyContract] pc
					ON [pc].[PolicyNumber] = [a].[policynumber] COLLATE DATABASE_DEFAULT
					--OR pc.[SectionReference] = [a].[policynumber] COLLATE DATABASE_DEFAULT
				LEFT JOIN [amlg].[dimRiskCode] rc
					on [rc].[RiskCode] = [a].[riskcode] COLLATE DATABASE_DEFAULT and rc.[IsCurrent] = 1

			UNION ALL

			SELECT [PolicyContractKey] = [pc].[PolicyContractKey],
				   [RiskCodeKey] = ISNULL([rc].[RiskCodeKey],-1),
				   [RiskCodeSplitPercentage] = CONVERT(DECIMAL(18,8) ,[a].[riskcodesplitpc] / totalSplit),
				   [SourceRiskCodeSplitPercentage] = CONVERT( DECIMAL(18,8) , [a].[riskcodesplitpc] / 100),
				   ISNULL([a].[riskcode],'') [riskcode],
				   ISNULL(pc.[PolicyTypeCode],'') [PolicyTypeCode],
				   -1 AS SolvencyClassKey, -- updated below
				   -1 AS SolvencyCountryKey  -- updated below
			FROM [EDW_PREPROD].[lloyds].[TBL_LLYDS_RISKSPLITS] a 
				JOIN [total] b
				ON [b].[policynumber] = [a].[policynumber]
				JOIN [amlg].[PolicyContract] pc
					ON [pc].[PolicyNumber] <> [a].[policynumber] COLLATE DATABASE_DEFAULT
					AND pc.[SectionReference] = [a].[policynumber] COLLATE DATABASE_DEFAULT
				LEFT JOIN [amlg].[dimRiskCode] rc
					on [rc].[RiskCode] = [a].[riskcode] COLLATE DATABASE_DEFAULT and rc.[IsCurrent] = 1
			) a

			-- set the solvency class key
			-- in mds the policy type is mapped to the method of placement code
			-- the method of placement code and risk code are then mapped to the solvency class key
			-- however the openbox method of placement may be overriden as it's inaccurate
			; WITH OpenBox_MOP AS
			(
			SELECT RTRIM(UPPER(PLCY_NBR)) COLLATE DATABASE_DEFAULT PLCY_NBR, 
					CASE WHEN [llo].[PolicyExcessUSD] <> 0 THEN 1 ELSE 0 END AS IsNonProportional
			FROM [EDW_PREPROD].dbo.LOOKUP_LLOYDS_OPENBOX llo
			LEFT JOIN [EDW_PREPROD].dbo.MAP_POLICY_DIRECT mpd ON llo.PolicyNumber = mpd.PLCY_NBR AND	mpd.END_DATE = '9999/12/31' AND mpd.PLCY_SECT = '$NOOID'
			WHERE BusinessType = 'DIRECT'
			AND CASE WHEN ISNULL([REASSRD_NAME], 'Uncoded') = 'Uncoded' THEN 0 ELSE 1 END  = 1 -- determines that this is a reinsurance and not a direct policy
			)
			UPDATE a
			SET [a].[SolvencyClassKey] = ISNULL(sc.[SolvencyClassKey],-1)
			FROM [#splits] a 
			JOIN [amlg].[dimPolicyContract] pc ON [pc].[PolicyContractKey] = [a].[PolicyContractKey]
			JOIN [MDS].[mdm].[Method_Of_Placement] mop
				ON a.[PolicyTypeCode] = mop.[Code] COLLATE DATABASE_DEFAULT
			LEFT JOIN [OpenBox_MOP] op
				ON op.[PLCY_NBR] = pc.[PolicyNumber]
				--AND mop.[Lloyds Method of Placement_Code] = 'Direct' -- override direct only
			JOIN [MDS].[mdm].[Lloyds_Solvency_Class_Mapping] scm ON 
				CASE 
					WHEN mop.[Lloyds Method of Placement_Code] = 'Direct' AND [op].[IsNonProportional] = 1 THEN 'Non-Proportional RI'
					WHEN mop.[Lloyds Method of Placement_Code] = 'Direct' AND [op].[IsNonProportional] = 0 THEN 'Proportional RI'
					ELSE mop.[Lloyds Method of Placement_Code]
				END
				= scm.[Lloyds Method of Placement_Code] AND [a].[riskcode] = scm.[Lloyds Risk Code_Code] COLLATE DATABASE_DEFAULT
			JOIN [amlg].[dimSolvencyClass] sc ON scm.[Solvency Class_Code] COLLATE DATABASE_DEFAULT = sc.[src_Code] AND [sc].[IsCurrent] = 1

			/*
			Use the solvency class to set the country
			*/
			UPDATE a
			SET [a].[SolvencyLocationKey] = 		COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[RiskLocationKey] END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
								br.LocationKey
							 ) 
			FROM [#splits] a 		
			JOIN [amlg].[dimPolicyContract] pc ON [pc].[PolicyContractKey] = [a].[PolicyContractKey]
			JOIN	[amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
			JOIN	[amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
			JOIN [amlg].[dimSolvencyClass] sc ON a.[SolvencyClassKey] = sc.[SolvencyClassKey]

			INSERT INTO #splits
			(
				[PolicyContractKey],
				[RiskCodeKey],
				[SolvencyClassKey],
				[SolvencyLocationKey],
				[RiskCodeSplitPercentage],
				[SourceRiskCodeSplitPercentage]
			)
			SELECT
				[PolicyContractKey],
				[RiskCodeKey],
				[SolvencyClassKey],
				[SolvencyLocationKey],
				[RiskCodeSplitPercentage]*-1.0,
				[SourceRiskCodeSplitPercentage]*-1.0
			FROM [amlg].[brdgeRiskSplit]

			INSERT INTO [amlg].[brdgeRiskSplit] WITH (TABLOCK)
			(
				[InsertAuditKey],
				[PolicyContractKey],
				[RiskCodeKey],
				[SolvencyClassKey],
				[SolvencyLocationKey],
				[RiskCodeSplitPercentage],
				[SourceRiskCodeSplitPercentage]
			)
			SELECT 
				[InsertAuditKey] = @intAuditKey,
				[PolicyContractKey],
				[RiskCodeKey],
				[SolvencyClassKey],
				[SolvencyLocationKey],
				[RiskCodeSplitPercentage] = SUM([RiskCodeSplitPercentage]),
				[SourceRiskCodeSplitPercentage] = SUM([SourceRiskCodeSplitPercentage])
			FROM [#splits]
			GROUP BY	
				[PolicyContractKey],
				[RiskCodeKey],
				[SolvencyClassKey],
				[SolvencyLocationKey]
			HAVING
				SUM([RiskCodeSplitPercentage]) <> 0
				OR SUM([SourceRiskCodeSplitPercentage]) <> 0

			UPDATE STATISTICS [amlg].[brdgeRiskSplit]
		END
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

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
			@ps_parameter = @vchJurisdictionCode
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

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
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

