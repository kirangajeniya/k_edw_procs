-- Database: AW_SRC
-- Schema: Vault
-- Procedure: Load_From_Topside


CREATE procedure vault.Load_From_Topside
@ReasonForChange varchar(255)
as
/*Exec vault.Load_From_Topside @ReasonForChange='400kVarianceHistoricalCorrections'*/
/*Account*/
INSERT INTO [Vault].[Account]
           ([FileId]
           ,[FileName]
           ,[InsuredId]
           ,[GenericTransactionID]
           ,[InsuredName]
           ,[InsuredAddressLine1]
           ,[InsuredAddressLine2]
           ,[InsuredAddressLine3]
           ,[InsuredSubdivision]
           ,[InsuredCity]
           ,[InsuredPostalCode]
           ,[InsuredCounty]
           ,[InsuredCountry]
           ,[InsuredEmail]
           ,[InsuredPhone]
           ,[InsuredFEIN]
           ,[Inserted_Date]
           ,[Lastupdateddate]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag])

SELECT  [FileId]
      ,[FileName]
      ,[InsuredId]
      ,[GenericTransactionID]
      ,[InsuredName]
      ,[InsuredAddressLine1]
      ,[InsuredAddressLine2]
      ,[InsuredAddressLine3]
      ,[InsuredSubdivision]
      ,[InsuredCity]
      ,[InsuredPostalCode]
      ,[InsuredCounty]
      ,[InsuredCountry]
      ,[InsuredEmail]
      ,[InsuredPhone]
      ,[InsuredFEIN]
      ,[Inserted_Date]
      ,[Lastupdateddate]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,1 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Account_topside]
  where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

 /*Additional Fields*/

-- INSERT INTO [Vault].[AdditionalFields]
--           ([FileId]
--           ,[FileName]
--           ,[TransactionId]
--           ,[HouseType]
--           ,[StateCode]
--           ,[Dwelling]
--           ,[OtherPermanentstruc]
--           ,[Contents]
--           ,[LossOfUse]
--           ,[PersonalLiability]
--           ,[Medical]
--           ,[SumpPumpSewersDrains]
--           ,[ResidenceType]
--           ,[Tiv]
--           ,[Hurricane/WindDeductible]
--           ,[AopDeductible]
--           ,[HomeSystemsLimit]
--           ,[CyberLimit]
--           ,[LiabExtension]
--           ,[HspIncl]
--           ,[CoverageCode]
--           ,[TerritoryCode]
--           ,[SublineCode]
--           ,[ServiceLine]
--           ,[Occupancy]
--           ,[RoofShape]
--           ,[OpeningProtection]
--           ,[WindMitigationCredits]
--           ,[UninsuredUnderinsuredLiability]
--           ,[EmploymentPracticesLiability]
--           ,[DirectorsAndOfficersLiability]
--           ,[LocationCoverageID_New]
--           ,[UninsuredUnderinsuredMotoristLiability]
--           ,[ExcessLiabilityCoverage]
--           ,[ArticleType]
--           ,[BlanketCoverage]
--           ,[BlanketSingleArticleLimit]
--           ,[BlanketHighestValueItem]
--           ,[ScheduleCoverage]
--           ,[ScheduledHighestValueLimit]
--           ,[GenericInstanceNumber]
--           ,[ConstructionFlag]
--           ,[SLATransaction]
--           ,[PolicyTerm]
--           ,[Inserted_Date]
--           ,[Row_Status]
--           ,[Error_Message]
--           ,[Proccessed_Flag]
--           ,[LuxPropertyId])

--SELECT  [FileId]
--      ,[FileName]
--      ,[TransactionId]
--      ,[HouseType]
--      ,[StateCode]
--      ,[Dwelling]
--      ,[OtherPermanentstruc]
--      ,[Contents]
--      ,[LossOfUse]
--      ,[PersonalLiability]
--      ,[Medical]
--      ,[SumpPumpSewersDrains]
--      ,[ResidenceType]
--      ,[Tiv]
--      ,[Hurricane/WindDeductible]
--      ,[AopDeductible]
--      ,[HomeSystemsLimit]
--      ,[CyberLimit]
--      ,[LiabExtension]
--      ,[HspIncl]
--      ,[CoverageCode]
--      ,[TerritoryCode]
--      ,[SublineCode]
--      ,[ServiceLine]
--      ,[Occupancy]
--      ,[RoofShape]
--      ,[OpeningProtection]
--      ,[WindMitigationCredits]
--      ,[UninsuredUnderinsuredLiability]
--      ,[EmploymentPracticesLiability]
--      ,[DirectorsAndOfficersLiability]
--      ,[LocationCoverageID_New]
--      ,[UninsuredUnderinsuredMotoristLiability]
--      ,[ExcessLiabilityCoverage]
--      ,[ArticleType]
--      ,[BlanketCoverage]
--      ,[BlanketSingleArticleLimit]
--      ,[BlanketHighestValueItem]
--      ,[ScheduleCoverage]
--      ,[ScheduledHighestValueLimit]
--      ,[GenericInstanceNumber]
--      ,[ConstructionFlag]
--      ,[SLATransaction]
--      ,[PolicyTerm]
--      ,[Inserted_Date]
--      ,[Row_Status]
--      ,[Error_Message]
--      ,1 as [Proccessed_Flag]
--      ,[LuxPropertyId]
--  FROM [AW_SRC].[Vault].[AdditionalFields_topside]
--   where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

/*Producer_Contact*/

  INSERT INTO [Vault].[Producer_Contact]
           ([FileId]
           ,[FileName]
           ,[GenericTransactionID]
           ,[ProducerId]
           ,[ProducerName]
           ,[ProducerNameGroup]
           ,[ProducerAddressLine1]
           ,[ProducerAddressLine2]
           ,[ProducerCity]
           ,[ProducerState]
           ,[ProducerZipCode]
           ,[ProducerZip4Code]
           ,[ProducerPhone]
           ,[ProducerFax]
           ,[ProducerEmail]
           ,[ProducerType]
           ,[Producer_dist_Designation]
           ,[Agency_SL_License]
           ,[Partner_Type]
           ,[ProducerInternalName]
           ,[ProducerZone]
           ,[ProducerCountry]
           ,[ProducerManager]
           ,[LastUpdatedDate]
           ,[Inserted_Date]
           ,[EDW_BatchId]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag])

SELECT [FileId]
      ,[FileName]
      ,[GenericTransactionID]
      ,[ProducerId]
      ,[ProducerName]
      ,[ProducerNameGroup]
      ,[ProducerAddressLine1]
      ,[ProducerAddressLine2]
      ,[ProducerCity]
      ,[ProducerState]
      ,[ProducerZipCode]
      ,[ProducerZip4Code]
      ,[ProducerPhone]
      ,[ProducerFax]
      ,[ProducerEmail]
      ,[ProducerType]
      ,[Producer_dist_Designation]
      ,[Agency_SL_License]
      ,[Partner_Type]
      ,[ProducerInternalName]
      ,[ProducerZone]
      ,[ProducerCountry]
      ,[ProducerManager]
      ,[LastUpdatedDate]
      ,[Inserted_Date]
      ,[EDW_BatchId]
      ,[Row_Status]
      ,[Error_Message]
      ,1 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Producer_Contact_topside]
   where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

  /*Producer*/

    INSERT INTO [Vault].[Producer]
           ([FileId]
           ,[FileName]
           ,[GenericTransactionID]
           ,[ProducerId]
           ,[ProducerName]
           ,[ProducerNameGroup]
           ,[ProducerAddressLine1]
           ,[ProducerAddressLine2]
           ,[ProducerCity]
           ,[ProducerState]
           ,[ProducerZipCode]
           ,[ProducerZip4Code]
           ,[ProducerPhone]
           ,[ProducerFax]
           ,[ProducerEmail]
           ,[ProducerType]
           ,[Producer_dist_Designation]
           ,[Agency_SL_License]
           ,[Partner_Type]
           ,[ProducerInternalName]
           ,[ProducerZone]
           ,[ProducerCountry]
           ,[ProducerManager]
           ,[LastUpdatedDate]
           ,[inserted_date]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag])


SELECT  [FileId]
      ,[FileName]
      ,[GenericTransactionID]
      ,[ProducerId]
      ,[ProducerName]
      ,[ProducerNameGroup]
      ,[ProducerAddressLine1]
      ,[ProducerAddressLine2]
      ,[ProducerCity]
      ,[ProducerState]
      ,[ProducerZipCode]
      ,[ProducerZip4Code]
      ,[ProducerPhone]
      ,[ProducerFax]
      ,[ProducerEmail]
      ,[ProducerType]
      ,[Producer_dist_Designation]
      ,[Agency_SL_License]
      ,[Partner_Type]
      ,[ProducerInternalName]
      ,[ProducerZone]
      ,[ProducerCountry]
      ,[ProducerManager]
      ,[LastUpdatedDate]
      ,[inserted_date]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,1 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Producer_topside]
    where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

  /*Submission*/

  INSERT INTO [Vault].[Submission]
           ([FileId]
           ,[FileName]
           ,[GenericTransactionID]
           ,[SubmissionID]
           ,[AccountID]
           ,[PolicyNumber]
           ,[Productcode]
           ,[SubmissionEnteredDate]
           ,[PolicyEffectiveDate]
           ,[PolicyExpirationDate]
           ,[PolicyRetroDate]
           ,[CoverageLayer]
           ,[AttachmentPoint]
           ,[StackedOverSubmissionNumber]
           ,[IssuingCompany]
           ,[ExpiringPolicyNumber]
           ,[PremiumFinanced]
           ,[BillingFrequency]
           ,[BillingMethod]
           ,[AuditablePolicy]
           ,[InsuredId]
           ,[SurplusLinesName]
           ,[SurplusLinesAddressLine1]
           ,[SurplusLinesAddressLine2]
           ,[SurplusLinesAddressLine3]
           ,[SurplusLinesCity]
           ,[SurplusLinesSubdivision]
           ,[SurplusLinesPostalCode]
           ,[SurplusLinesCounty]
           ,[SurplusLinesCountry]
           ,[SurplusLinesAgentName]
           ,[SurplusLinesLicenseNumber]
           ,[SurplusLinesNJTRX]
           ,[SurplusLinesNHEMP]
           ,[ProducerId]
           ,[ProducerContactID]
           ,[ProductSegment]
           ,[UnderwriterLastName]
           ,[UnderwriterFirstName]
           ,[Branch]
           ,[BusinessType]
           ,[SpecialIndustryType]
           ,[SpecialIndustryClass]
           ,[TransactionCancellationDate]
           ,[TransactionCancellationType]
           ,[PrgmAdmCommissionPercentage]
           ,[DefenseInside]
           ,[Occurrence]
           ,[PerClaimLimit]
           ,[AggregateLimit]
           ,[PerClaimDeductible]
           ,[AggregateDeductible]
           ,[AssumedIndicator]
           ,[AdmittedIndicator]
           ,[AffiliatedPolicyEffectiveDate]
           ,[AffiliatedPolicyExpirationDate]
           ,[ReinsuranceDesignation]
           ,[LastUpdatedDate]
           ,[Inserted_Date]
           ,[EDW_BatchID]
           ,[PolicyTypeCode]
           ,[PolicyStatusCode]
           ,[BoundDate]
           ,[PolicyStatus]
           ,[Product_Description]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag]
           ,[Renewal_Suffix])

SELECT [FileId]
      ,[FileName]
      ,[GenericTransactionID]
      ,[SubmissionID]
      ,[AccountID]
      ,[PolicyNumber]
      ,[Productcode]
      ,[SubmissionEnteredDate]
      ,[PolicyEffectiveDate]
      ,[PolicyExpirationDate]
      ,[PolicyRetroDate]
      ,[CoverageLayer]
      ,[AttachmentPoint]
      ,[StackedOverSubmissionNumber]
      ,[IssuingCompany]
      ,[ExpiringPolicyNumber]
      ,[PremiumFinanced]
      ,[BillingFrequency]
      ,[BillingMethod]
      ,[AuditablePolicy]
      ,[InsuredId]
      ,[SurplusLinesName]
      ,[SurplusLinesAddressLine1]
      ,[SurplusLinesAddressLine2]
      ,[SurplusLinesAddressLine3]
      ,[SurplusLinesCity]
      ,[SurplusLinesSubdivision]
      ,[SurplusLinesPostalCode]
      ,[SurplusLinesCounty]
      ,[SurplusLinesCountry]
      ,[SurplusLinesAgentName]
      ,[SurplusLinesLicenseNumber]
      ,[SurplusLinesNJTRX]
      ,[SurplusLinesNHEMP]
      ,[ProducerId]
      ,[ProducerContactID]
      ,[ProductSegment]
      ,[UnderwriterLastName]
      ,[UnderwriterFirstName]
      ,[Branch]
      ,[BusinessType]
      ,[SpecialIndustryType]
      ,[SpecialIndustryClass]
      ,[TransactionCancellationDate]
      ,[TransactionCancellationType]
      ,[PrgmAdmCommissionPercentage]
      ,[DefenseInside]
      ,[Occurrence]
      ,[PerClaimLimit]
      ,[AggregateLimit]
      ,[PerClaimDeductible]
      ,[AggregateDeductible]
      ,[AssumedIndicator]
      ,[AdmittedIndicator]
      ,[AffiliatedPolicyEffectiveDate]
      ,[AffiliatedPolicyExpirationDate]
      ,[ReinsuranceDesignation]
      ,[LastUpdatedDate]
      ,[Inserted_Date]
      ,[EDW_BatchID]
      ,[PolicyTypeCode]
      ,[PolicyStatusCode]
      ,[BoundDate]
      ,[PolicyStatus]
      ,[Product_Description]
      ,[Row_Status]
      ,[Error_Message]
      ,1 as [Proccessed_Flag]
      ,[Renewal_Suffix]
  FROM [AW_SRC].[Vault].[Submission_topside]
    where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

  
  /*Transactions*/

  INSERT INTO [Vault].[TRANSACTIONS]
           ([FileId]
           ,[FileName]
           ,[GenericTransactionID]
           ,[PolicyNumber]
           ,[Productcode]
           ,[TransactionId]
           ,[SubmissionID]
           ,[PolicyEffectiveDate]
           ,[PolicyExpirationDate]
           ,[BillingFrequency]
           ,[BillingMethod]
           ,[InsuredId]
           ,[Branch]
           ,[BusinessType]
           ,[TransactionType]
           ,[TransactionEffectiveDate]
           ,[TransactionProcessedDate]
           ,[TransactionIssueDate]
           ,[AssumedIndicator]
           ,[ProducerId]
           ,[IssuingCompany]
           ,[GrossPremiumCurrency]
           ,[GrossPremiumAmount]
           ,[CoverageType]
           ,[PremiumCountry]
           ,[PremiumSubdivision]
           ,[PremiumPostalCode]
           ,[PremiumAllocationCurrency]
           ,[PremiumAllocationAmount]
           ,[PrgmAdmCommissionAmount]
           ,[PremiumAllocationSurcharges]
           ,[PremiumAllocationMiscTaxes]
           ,[PremiumAllocationPolicyFees]
           ,[PremiumAllocationMiscFees]
           ,[Surplus_Contribution]
           ,[FSLSO_FEE]
           ,[Brokerage_FEE]
           ,[Inspection_FEE]
           ,[MGA_Fee]
           ,[ReinsuranceDesignation]
           ,[Inserted_Date]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag])
SELECT [FileId]
      ,[FileName]
      ,[GenericTransactionID]
      ,[PolicyNumber]
      ,[Productcode]
      ,[TransactionId]
      ,[SubmissionID]
      ,[PolicyEffectiveDate]
      ,[PolicyExpirationDate]
      ,[BillingFrequency]
      ,[BillingMethod]
      ,[InsuredId]
      ,[Branch]
      ,[BusinessType]
      ,[TransactionType]
      ,[TransactionEffectiveDate]
      ,[TransactionProcessedDate]
      ,[TransactionIssueDate]
      ,[AssumedIndicator]
      ,[ProducerId]
      ,[IssuingCompany]
      ,[GrossPremiumCurrency]
      ,[GrossPremiumAmount]
      ,[CoverageType]
      ,[PremiumCountry]
      ,[PremiumSubdivision]
      ,[PremiumPostalCode]
      ,[PremiumAllocationCurrency]
      ,[PremiumAllocationAmount]
      ,[PrgmAdmCommissionAmount]
      ,[PremiumAllocationSurcharges]
      ,[PremiumAllocationMiscTaxes]
      ,[PremiumAllocationPolicyFees]
      ,[PremiumAllocationMiscFees]
      ,[Surplus_Contribution]
      ,[FSLSO_FEE]
      ,[Brokerage_FEE]
      ,[Inspection_FEE]
      ,[MGA_Fee]
      ,[ReinsuranceDesignation]
      ,[Inserted_Date]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,1 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[TRANSACTIONS_topside]
    where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

/*Coveragetrx*/
  INSERT INTO [Vault].[Coveragetrx]
           ([CoverageCurrentTermAmount]
           ,[Chargetype]
           ,[CoverageName]
           ,[CoverageID]
           ,[LocationCoverageID]
           ,[LocationCoverageID_New]
           ,[GenericTransactionID]
           ,[AddressLine1]
           ,[City]
           ,[County]
           ,[ZIPCode]
           ,[StateProvince]
           ,[Country]
           ,[TransactionID]
           ,[FileId]
           ,[FileName]
           ,[Inserted_Date]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,[GenericInstanceNumber]
           ,[ConstructionType]
           ,[ProtectionClass]
           ,[YearBuilt]
           ,[LuxPropertyid])

SELECT [CoverageCurrentTermAmount]
      ,[Chargetype]
      ,[CoverageName]
      ,[CoverageID]
      ,[LocationCoverageID]
      ,[LocationCoverageID_New]
      ,[GenericTransactionID]
      ,[AddressLine1]
      ,[City]
      ,[County]
      ,[ZIPCode]
      ,[StateProvince]
      ,[Country]
      ,[TransactionID]
      ,[FileId]
      ,[FileName]
      ,[Inserted_Date]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,[GenericInstanceNumber]
      ,[ConstructionType]
      ,[ProtectionClass]
      ,[YearBuilt]
      ,[LuxPropertyid]
  FROM [AW_SRC].[Vault].[Coveragetrx_topside]
    where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange

/*Declare to capture the ROwCount*/
Declare @Totalrows int
	
/*Create temp table to insert fileids to pass to update *_topside table and Error_master*/
CReate table #FileIdToProcess
(
ID int identity(1,1),
FIleid int
)

INsert into #FileIdToProcess
Select distinct fileid from  
[AW_SRC].[Vault].[TRANSACTIONS_topside]
    where  [Proccessed_Flag]=0 and [FileName]=@ReasonForChange
	
Select @Totalrows= @@ROWCOUNT

Declare @FileidCOunt int

set @FileidCOunt=1

While (@FileidCOunt<=@Totalrows)
Begin

declare @FileidIDValue bigint

Select @FileidIDValue= fileid from #FileIdToProcess where ID=@FileidCOunt

/*Update Coveragetrx_topside*/
Update [AW_SRC].[Vault].[Coveragetrx_topside]
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*TRANSACTIONS_topside*/
Update [AW_SRC].[Vault].TRANSACTIONS_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*Submission_topside*/
Update [AW_SRC].[Vault].Submission_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*AdditionalFields_topside*/
Update [AW_SRC].[Vault].AdditionalFields_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*Producer_topside*/
Update [AW_SRC].[Vault].Producer_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*Producer_Contact_topside*/
Update [AW_SRC].[Vault].Producer_Contact_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*Account_topside*/
Update [AW_SRC].[Vault].Account_topside
set [Proccessed_Flag]=1 where fileid=@FileidIDValue

/*Exec Error master table to eliminate Error Transactions*/
Exec [Vault].usp_Load_ThinFile_Error @FileidIDValue

Set @FileidCOunt=@FileidCOunt+1

End