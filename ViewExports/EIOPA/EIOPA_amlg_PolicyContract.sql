

CREATE   VIEW [amlg].[PolicyContract] 
AS

SELECT pc.[PolicyContractKey],
      pc.[InsertAuditKey],
      pc.[UpdateAuditKey],
      pc.[IsCurrent],
      pc.[src_Code],
      pc.[HashValue],
      pc.[OrganisationKey],
      pc.[PolicyNumber],
      pc.[SectionReference],
      pc.[PolicySource],
      pc.[UnderwritingYearKey] [UnderwritingYear],
      pc.[PolicyTypeCode],
      pc.[PolicyTypeName],
      pc.[ReassuredName],
      REPLACE(LTRIM(RTRIM(pc.[AssuredCompany])), CHAR(9), '') AS [AssuredCompany],
	  rl.[Location] [RiskLocation],
	  rc.[IsoEnglishShort] [RiskCountry],
	  rc.[IsoAlpha3Code] [RiskCountryCode],
	  al.[Location] [AssuredLocation],
	  ac.[IsoEnglishShort] [AssuredCountry],
	  ac.[IsoAlpha3Code] [AssuredCountryCode],
      pc.[BrokerGroup],
      pc.[BrokerCompany],
      pc.[BrokerCode],
      pc.[PolicyStatus],
      pc.[SectionStatus],
      pc.[IsActiveSectionStatus],
      CONVERT(CHAR(10), pc.[ActiveDate], 126) [ActiveDate],
      CONVERT(CHAR(10), pc.[InceptionDate], 126) [InceptionDate],
      CONVERT(CHAR(10), pc.[ExpiryDate], 126) [ExpiryDate],
      pc.[CoverageLength],
      pc.[MasterPolicy],
      pc.[CoverageType],
	  pc.[BinderFlag],
	  pc.[AgreementType],
	  pc.[MasterAgreementType],
	  pc.[IsSubjectToFSCS]
  FROM [amlg].[dimPolicyContract] pc
  JOIN [amlg].[dimLocation] al ON al.[LocationKey] = pc.[AssuredLocationKey]
  JOIN [amlg].[dimCountry] ac ON ac.[CountryKey] = al.[CountryKey]
  JOIN [amlg].[dimLocation] rl ON rl.[LocationKey] = pc.[RiskLocationKey]
  JOIN [amlg].[dimCountry] rc ON rc.[CountryKey] = rl.[CountryKey]
   
