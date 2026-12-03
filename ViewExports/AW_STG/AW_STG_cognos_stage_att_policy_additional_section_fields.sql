
CREATE VIEW [cognos].[stage_att_policy_additional_section_fields]
AS

SELECT 
	 be_id
	,[PolicyCode]
      ,[SectionCode]
      ,[TransactionId]
      ,[HouseType]
      ,[StateCode]
      ,[Dwelling]
      ,[OtherPermanentstruc]
      ,[Contents]
      ,[LossOfUse]
      ,[PersonalLiability]
      ,[Medical]
      ,[SumpPumpSewersDrains]
      ,[ResidenceType]
      ,[Tiv]
      ,[Hurricane/WindDeductible]
      ,[AopDeductible]
      ,[HomeSystemsLimit]
      ,[CyberLimit]
      ,[LiabExtension]
      ,[HspIncl]
      ,[CoverageCode]
      ,[TerritoryCode]
      ,[SublineCode]
      ,[ServiceLine]
      ,[Occupancy]
      ,[RoofShape]
      ,[OpeningProtection]
      ,[WindMitigationCredits]
      ,[UninsuredUnderinsuredLiability]
      ,[EmploymentPracticesLiability]
      ,[DirectorsAndOfficersLiability]
      ,[LocationCoverageID_New]
      ,[UninsuredUnderinsuredMotoristLiability]
      ,[ExcessLiabilityCoverage]
      ,[ArticleType]
      ,[BlanketCoverage]
      ,[BlanketSingleArticleLimit]
      ,[BlanketHighestValueItem]
      ,[ScheduleCoverage]
      ,[ScheduledHighestValueLimit]
      ,[GenericInstanceNumber]
      ,[ConstructionFlag]
      ,[SLATransaction]
	  	  ,hash_value
	,old_be_id	

FROM
	(
		SELECT
			 be_id 
		,[PolicyCode]
      ,[SectionCode]
      ,[TransactionId]
      ,[HouseType]
      ,[StateCode]
      ,[Dwelling]
      ,[OtherPermanentstruc]
      ,[Contents]
      ,[LossOfUse]
      ,[PersonalLiability]
      ,[Medical]
      ,[SumpPumpSewersDrains]
      ,[ResidenceType]
      ,[Tiv]
      ,[Hurricane/WindDeductible]
      ,[AopDeductible]
      ,[HomeSystemsLimit]
      ,[CyberLimit]
      ,[LiabExtension]
      ,[HspIncl]
      ,[CoverageCode]
      ,[TerritoryCode]
      ,[SublineCode]
      ,[ServiceLine]
      ,[Occupancy]
      ,[RoofShape]
      ,[OpeningProtection]
      ,[WindMitigationCredits]
      ,[UninsuredUnderinsuredLiability]
      ,[EmploymentPracticesLiability]
      ,[DirectorsAndOfficersLiability]
      ,[LocationCoverageID_New]
      ,[UninsuredUnderinsuredMotoristLiability]
      ,[ExcessLiabilityCoverage]
      ,[ArticleType]
      ,[BlanketCoverage]
      ,[BlanketSingleArticleLimit]
      ,[BlanketHighestValueItem]
      ,[ScheduleCoverage]
      ,[ScheduledHighestValueLimit]
      ,[GenericInstanceNumber]
      ,[ConstructionFlag]
      ,[SLATransaction]
			,p.old_be_id			
			,LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1', 
								(								
								  CAST(ISNULL(s.[PolicyCode], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[SectionCode], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[TransactionId], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[HouseType], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[StateCode], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Dwelling], 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.[OtherPermanentstruc], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Contents], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[LossOfUse], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[PersonalLiability], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Medical], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[SumpPumpSewersDrains], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[ResidenceType], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Tiv], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Hurricane/WindDeductible], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[AopDeductible], 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.[HomeSystemsLimit], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[CyberLimit], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[LiabExtension], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[HspIncl], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[CoverageCode], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[TerritoryCode], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[SublineCode], 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.[ServiceLine], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[Occupancy], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[RoofShape], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[OpeningProtection], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[WindMitigationCredits], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[UninsuredUnderinsuredLiability], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[EmploymentPracticesLiability], 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.[DirectorsAndOfficersLiability], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[LocationCoverageID_New], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[UninsuredUnderinsuredMotoristLiability], 0) AS VARCHAR(255))
									+ CAST(ISNULL(s.[ExcessLiabilityCoverage], 0) AS VARCHAR(255))
									+ CAST(ISNULL(s.[ArticleType], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[BlanketCoverage], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[BlanketSingleArticleLimit], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[BlanketHighestValueItem], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[ScheduleCoverage], 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.[ScheduledHighestValueLimit], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[GenericInstanceNumber], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[ConstructionFlag], 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.[SLATransaction], 0) AS VARCHAR(255))
							      )), 2)) AS hash_value

		FROM 
			[AW_STG].[kalido].[att_policy_additional_section_fields] s WITH (NOLOCK) INNER JOIN
			[EDW_PREPROD].[cognos].[att_plcy_sect] AS p WITH (NOLOCK) ON s.SectionCode = p.plcy_sect_cd  AND p.end_date = '9999-12-31' 

	) source_data  
		

