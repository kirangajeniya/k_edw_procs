-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Retrieve_Transactions


CREATE procedure vault.usp_Retrieve_Transactions
@ReasonForChange varchar(255)

/*Exec  vault.usp_Retrieve_Transactions @ReasonForChange='400kVarianceHistoricalCorrections'*/
as

declare @fileidCalc int
declare @Transactionid bigint/*TransactionID to use in cursor*/
declare @ReasonForChangeId int

/*Select calculation with respect to reasonchange*/
select @fileidCalc= Calculation from AW_src.[Vault].ReasonsForChange_Topside where ReasonForChange=@ReasonForChange and ActiveFlag=1

Select @ReasonForChangeId= ReasonForChangeId from AW_src.[Vault].ReasonsForChange_Topside where ReasonForChange=@ReasonForChange and ActiveFlag=1

/* get current_partition_date*/

declare @current_partition_date datetime 
set @current_partition_date= (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

/*Insert relevant transactions into temp table */
/*Create temp table to load the transactions*/
IF OBJECT_ID('tempdb..#test_Transactions') IS NOT NULL
BEGIN
DROP TABLE #test_Transactions
END
 SELECT distinct t.TransactionId  as Transactionid
 into #test_Transactions
FROM AW_SRC.Vault.TRANSACTIONS T
join  AW_SRC.[Vault].TransactionCorrections_History th on th.Transactionid=t.TransactionId 
WHERE  T.Row_Status<>'Failed' and th.ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'


/*Insert Transactions into temp table for loading into Coveragetrx table only for 'HSBOneShieldCorrections','OtherOneShieldCorrections' change*/
--IF OBJECT_ID('tempdb..#test_coveragetrx_transactions') IS NOT NULL
--BEGIN
--DROP TABLE #test_coveragetrx_transactions
--END
--select ct.CoverageID, CoverageCurrentTermAmount,ct.GenericTransactionID,CoverageName,ct.LocationCoverageID_New,ct.LuxPropertyid,ct.Chargetype
--into #test_coveragetrx_transactions
-- from 
--AW_SRC.Vault.TRANSACTIONS T
--     INNER JOIN AW_SRC.Vault.Coveragetrx Ct ON Ct.TransactionID=T.TransactionId AND t.Row_Status=ct.Row_Status
--	 join  AW_SRC.[Vault].TransactionCorrections_History th on th.Transactionid=t.TransactionId 
--WHERE T.Row_Status<>'Failed' and th.ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'
--/*Check with Sekhar*/and Coverageid=475924

/*declare cursor*/
declare Transactions Cursor for
select Transactionid from  #test_Transactions
open Transactions
fetch next from Transactions into @Transactionid

while @@FETCH_STATUS = 0
begin
/*Account*/
INSERT INTO [Vault].[Account_topside]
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

SELECT distinct FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
      ,[InsuredId]
	  ,th.NewTransactionId as [GenericTransactionID]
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
       ,getdate() as [Inserted_Date]
      ,[Lastupdateddate]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,0 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Account] a
  join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=a.[GenericTransactionID]
  where [GenericTransactionID]=@Transactionid and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'

  /*AdditionalFields*/

INSERT INTO [Vault].[AdditionalFields_topside]
           ([FileId]
           ,[FileName]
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
           ,[PolicyTerm]
           ,[Inserted_Date]
           ,[Row_Status]
           ,[Error_Message]
           ,[Proccessed_Flag]
           ,[LuxPropertyId])

SELECT distinct FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
      ,th.NewTransactionId as TransactionId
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
      ,[PolicyTerm]
      ,getdate() as [Inserted_Date]
      ,isnull([Row_Status],'Processed') as [Row_Status]
      ,[Error_Message]
      ,0 as [Proccessed_Flag]
      ,[LuxPropertyId]
  FROM [AW_SRC].[Vault].[AdditionalFields] af
    join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=af.TransactionId
  where af.[TransactionId]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'


/*Producer_Contact*/

INSERT INTO [Vault].[Producer_Contact_topside]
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

SELECT distinct  FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
        ,th.NewTransactionId as [GenericTransactionID] 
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
       ,getdate() as [Inserted_Date]
      ,[EDW_BatchId]
      ,[Row_Status]
      ,[Error_Message]
      ,0 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Producer_Contact] pc
      join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=pc.[GenericTransactionID]
  where [GenericTransactionID]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'


  /*Producer*/

  INSERT INTO [Vault].[Producer_topside]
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
SELECT distinct  FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
  , th.NewTransactionId as [GenericTransactionID] 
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
       ,getdate() as [Inserted_Date]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,0 as [Proccessed_Flag]
  FROM [AW_SRC].[Vault].[Producer] p
        join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=p.[GenericTransactionID]
  where [GenericTransactionID]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'

/*Submission*/
  INSERT INTO [Vault].[Submission_topside]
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

SELECT distinct  FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
  ,th.NewTransactionId as [GenericTransactionID] 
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
       ,getdate() as [Inserted_Date]
      ,[EDW_BatchID]
      ,[PolicyTypeCode]
      ,[PolicyStatusCode]
      ,[BoundDate]
      ,[PolicyStatus]
      ,[Product_Description]
      ,[Row_Status]
      ,[Error_Message]
      ,0 as [Proccessed_Flag]
      ,[Renewal_Suffix]
  FROM [AW_SRC].[Vault].[Submission] s
  join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=s.[GenericTransactionID]
  where [GenericTransactionID]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'



  /*Transactions*/

  INSERT INTO [Vault].[TRANSACTIONS_topside]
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
select distinct  FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
           ,th.NewTransactionId as [GenericTransactionID] 
           ,[PolicyNumber]
           ,[Productcode]
           ,th.NewTransactionId as [TransactionID]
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
           ,@current_partition_date as [TransactionIssueDate]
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
            ,getdate() as [Inserted_Date]
           ,[EDW_BatchID]
           ,[Row_Status]
           ,[Error_Message]
           ,0 as [Proccessed_Flag]
		from vault.TRANSACTIONS t
		      join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=t.[GenericTransactionID]
		where [GenericTransactionID]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'

--	if(@ReasonForChange not in ('HSBOneShieldCorrections','OtherOneShieldCorrections','400kVarianceHistoricalCorrections'))
--	begin 
--	INSERT INTO [Vault].[Coveragetrx_topside]
--           ([CoverageCurrentTermAmount]
--           ,[Chargetype]
--           ,[CoverageName]
--           ,[CoverageID]
--           ,[LocationCoverageID]
--           ,[LocationCoverageID_New]
--           ,[GenericTransactionID]
--           ,[AddressLine1]
--           ,[City]
--           ,[County]
--           ,[ZIPCode]
--           ,[StateProvince]
--           ,[Country]
--           ,[TransactionID]
--           ,[FileId]
--           ,[FileName]
--           ,[Inserted_Date]
--           ,[EDW_BatchID]
--           ,[Row_Status]
--           ,[Error_Message]
--           ,[GenericInstanceNumber]
--           ,[ConstructionType]
--           ,[ProtectionClass]
--           ,[YearBuilt]
--           ,[LuxPropertyid]
--		   ,[Proccessed_Flag])
--	select distinct [CoverageCurrentTermAmount]
--      ,[Chargetype]
--      ,[CoverageName]
--      ,[CoverageID]
--      ,[LocationCoverageID]
--      ,[LocationCoverageID_New]
--      ,NewTransactionId as [GenericTransactionID]
--      ,[AddressLine1]
--      ,[City]
--      ,[County]
--      ,[ZIPCode]
--      ,[StateProvince]
--      ,[Country]
--      ,NewTransactionId as [TransactionID]
--      ,FileId+@fileidCalc as  [FileId]
--      ,@ReasonForChange as [FileName]
--      ,getdate() as [Inserted_Date]
--      ,[EDW_BatchID]
--      ,[Row_Status]
--      ,[Error_Message]
--      ,[GenericInstanceNumber]
--      ,[ConstructionType]
--      ,[ProtectionClass]
--      ,[YearBuilt]
--      ,[LuxPropertyid]
--	  ,0 as [Proccessed_Flag]
--	  from  [Vault].[Coveragetrx] cov join
--	   [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=cov.[GenericTransactionID]
--		where [GenericTransactionID]=@Transactionid and [ExpirationDate]='9999-12-31 00:00:00:000'

--		end

--if(@ReasonForChange='400kVarianceHistoricalCorrections')
--begin 
	INSERT INTO [Vault].[Coveragetrx_topside]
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
           ,[LuxPropertyid]
		   ,[Proccessed_Flag])
	select distinct [CoverageCurrentTermAmount]
      ,[Chargetype]
      ,[CoverageName]
      ,[CoverageID]
      ,[LocationCoverageID]
      ,[LocationCoverageID_New]
      ,NewTransactionId as [GenericTransactionID]
      ,[AddressLine1]
      ,[City]
      ,[County]
      ,[ZIPCode]
      ,[StateProvince]
      ,[Country]
      ,NewTransactionId as [TransactionID]
      ,FileId+@fileidCalc as  [FileId]
      ,@ReasonForChange as [FileName]
      ,getdate() as [Inserted_Date]
      ,[EDW_BatchID]
      ,[Row_Status]
      ,[Error_Message]
      ,[GenericInstanceNumber]
      ,[ConstructionType]
      ,[ProtectionClass]
      ,[YearBuilt]
      ,[LuxPropertyid]
	  ,0 as [Proccessed_Flag]
	  from  sandbox.[Vault].[Coveragetrx_missing_febdata] cov join
	   [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=cov.[GenericTransactionID]
		where [GenericTransactionID]=@Transactionid  and ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'
--end
  fetch next from Transactions into @Transactionid
end

close Transactions
deallocate Transactions

--if(@ReasonForChange in ('HSBOneShieldCorrections','OtherOneShieldCorrections'))
--begin
--/*Coveragetrx_topside*/
--INSERT INTO [Vault].[Coveragetrx_topside]
--           ([CoverageCurrentTermAmount]
--           ,[Chargetype]
--           ,[CoverageName]
--           ,[CoverageID]
--           ,[LocationCoverageID]
--           ,[LocationCoverageID_New]
--           ,[GenericTransactionID]
--           ,[AddressLine1]
--           ,[City]
--           ,[County]
--           ,[ZIPCode]
--           ,[StateProvince]
--           ,[Country]
--           ,[TransactionID]
--           ,[FileId]
--           ,[FileName]
--           ,[Inserted_Date]
--           ,[EDW_BatchID]
--           ,[Row_Status]
--           ,[Error_Message]
--           ,[GenericInstanceNumber]
--           ,[ConstructionType]
--           ,[ProtectionClass]
--           ,[YearBuilt]
--           ,[LuxPropertyid]
--		   ,[Proccessed_Flag])
--select distinct  test.[CoverageCurrentTermAmount]
--      ,test.[Chargetype]
--      ,test.[CoverageName]
--      ,test.[CoverageID]
--      ,[LocationCoverageID]
--      ,cov.[LocationCoverageID_New]
--      ,th.NewTransactionId as [GenericTransactionID]
--      ,[AddressLine1]
--      ,[City]
--      ,[County]
--      ,[ZIPCode]
--      ,[StateProvince]
--      ,[Country]
--      ,th.BigIntTransactionIdHash as [TransactionID]
--      ,FileId+@fileidCalc as  [FileId]
--      ,@ReasonForChange as [FileName]
--      ,getdate() as [Inserted_Date]
--      ,[EDW_BatchID]
--      ,[Row_Status]
--      ,[Error_Message]
--      ,[GenericInstanceNumber]
--      ,[ConstructionType]
--      ,[ProtectionClass]
--      ,[YearBuilt]
--      ,cov.[LuxPropertyid]
--	  ,0 as [Proccessed_Flag]
--	  from  [Vault].[Coveragetrx] cov join
--	  #test_coveragetrx_transactions test on cov.TransactionID=test.GenericTransactionID and cov.LocationCoverageID_New=test.LocationCoverageID_New and isnull(cov.LuxPropertyid,0)=isnull(test.LuxPropertyid,0)
--									 /*Check with Sekhar*/and test.CoverageID=cov.CoverageID
--	        join [AW_SRC].[Vault].TransactionCorrections_History th on th.TransactionId=cov.[GenericTransactionID]  and ReasonForChangeId=@ReasonForChangeId
--	where [ExpirationDate]='9999-12-31 00:00:00:000'

--end

/*Update [AW_SRC].[Vault].TransactionCorrections_History table to update ExpirationDate to current for Transactions already processed  */

Update [AW_SRC].[Vault].TransactionCorrections_History set [ExpirationDate]=getdate()
where ReasonForChangeId=@ReasonForChangeId and [ExpirationDate]='9999-12-31 00:00:00:000'

/*Exec stored proc to load data from Topside into original tables*/
Exec vault.Load_From_Topside  @ReasonForChange