-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Submission


CREATE procedure VAULT.usp_Load_ThinFile_Submission @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_Submission @FileID=100000*/
BEGIN 
/*Load Submission*/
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
           ,[Renewal_Suffix]
		   ,GD1)
select tfs.FileId
,tfs.FileName
,tfs.TransactionId as [GenericTransactionID]
,tfs.SubmissionId as SubmissionID
,REPLACE(AssuredCode,'VAULTA','') as AccountID
,replace(tfs.PolicyNumber,' ','') as PolicyNumber
,case when tfs.productdepartmentcode='VLTHC' then 'Vault Home complete' when tfs.productdepartmentcode='VLTXL' then 'Vault Excess Liability' else NULL end as [Productcode]
,NULL as SubmissionEnteredDate
,tfs.EffectiveDate as PolicyEffectiveDate
,tfs.DATEEXPIRATION as PolicyExpirationDate
,NULL as [PolicyRetroDate]
,tfs.occupancy as CoverageLayer
,NULL as AttachmentPoint
,NULL as StackedOverSubmissionNumber
,tfs.company as [IssuingCompany]
,NULL as ExpiringPolicyNumber
,NULL as PremiumFinanced
,tf.BillingFrequency as BillingFrequency
,NULL as BillingMethod
,NULL as AuditablePolicy
,REPLACE(AssuredCode,'VAULTA','') as [InsuredId]/*Check if this is correct with Sekhar*/
,tfs.Product  as [SurplusLinesName]
,NULL as [SurplusLinesAddressLine1]
,NULL as [SurplusLinesAddressLine2]
,NULL as [SurplusLinesAddressLine3]
,NULL as [SurplusLinesCity]
,NULL as [SurplusLinesSubdivision]
,NULL as [SurplusLinesPostalCode]
,NULL as [SurplusLinesCounty]
,'United States' as [SurplusLinesCountry]
,NULL as [SurplusLinesAgentName]
,NULL as [SurplusLinesLicenseNumber]
,NULL as [SurplusLinesNJTRX]
,NULL as [SurplusLinesNHEMP]
,tfs.ProducerCode as ProducerId
,NULL as ProducerContactID
,tfs.Product as ProductSegment
,tfs.UwLastName as UnderwriterLastName
,tfs.UwFirstName as UnderwriterFirstName
,case when tfs.Branch='Miami' then 'AWAC Miami' end as Branch
,NULL as BusinessType
,NULL as SpecialIndustryType
,NULL as SpecialIndustryClass
,case when PolicyStatus<>'Active' then tfs.EffectiveDate else NULL end as TransactionCancellationDate
,NULL as TransactionCancellationType
,NULL as PrgmAdmCommissionPercentage
,NULL as DefenseInside
,NULL as Occurrence
,NULL as PerClaimLimit
,NULL as AggregateLimit
,NULL as PerClaimDeductible
,NULL as AggregateDeductible
,case when tfs.AssumedIndicator='N' then 'Non-Admitted' when tfs.AssumedIndicator='Y' then 'Admitted' else 'Unknown' end as AssumedIndicator
--,case when tfs.AdmittedIndicator='N' then 'Non-Admitted' when tfs.AdmittedIndicator='Y' then 'Admitted' else 'Unknown' end as AdmittedIndicator
,tfs.AdmittedIndicator as AdmittedIndicator
,NULL as AffiliatedPolicyEffectiveDate
,NULL as AffiliatedPolicyExpirationDate
,NULL as ReinsuranceDesignation
,getdate() as LastUpdatedDate
,getdate() as [Inserted_Date]
,NULL as [EDW_BatchID]
,NULL as PolicyTypeCode
,NULL as PolicyStatusCode
,NULL as BoundDate
,tfs.PolicyStatus as PolicyStatus
,NULL as Product_Description
,'Processed' as [Row_Status]
,tfs.[Error_Message]
,tfs.[Proccessed_Flag]
,NULL as Renewal_Suffix
,case when tfs.GD1='UNQORK' then 'UNQORK' else NULL end as GD1
from vault.ThinFileStag tfs
--left join  [Vault].[Account] a on tfs.customer=a.InsuredName and tfs.TransactionId=a.GenericTransactionID
left join DM_DataStandard.[Vault].ThinFileBillingFrequency tf on tf.InstallmentNumber=case when tfs.InstallmentNumber=2 then 1 else  tfs.InstallmentNumber end
where fileid=@FileID



END


