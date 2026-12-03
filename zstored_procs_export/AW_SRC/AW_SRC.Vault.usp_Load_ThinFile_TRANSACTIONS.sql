-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_TRANSACTIONS


CREATE procedure VAULT.usp_Load_ThinFile_TRANSACTIONS @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_TRANSACTIONS @FileID=100000*/
BEGIN 
/*Load Transactions*/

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

select 
tfs.FileId
,tfs.FileName
,tfs.TransactionId as [GenericTransactionID]
,replace(tfs.PolicyNumber,' ','') as PolicyNumber
,case when tfs.productdepartmentcode='VLTHC' then 'Vault Home complete' when tfs.productdepartmentcode='VLTXL' then 'Vault Excess Liability' else NULL end  as [Productcode]
,tfs.TransactionId
--,sub.SubmissionID as [SubmissionID]
,tfs.submissionid as [SubmissionID]
,tfs.EffectiveDate as PolicyEffectiveDate
,tfs.DATEEXPIRATION as PolicyExpirationDate
,tf.BillingFrequency as [BillingFrequency]
,NULL as [BillingMethod]
,REPLACE(AssuredCode,'VAULTA','') as [InsuredId]
,tfs.Branch as [Branch]
,NULL as [BusinessType]
,tfs.Trans as [TransactionType]
,tfs.EffectiveDate as [TransactionEffectiveDate]
,tfs.Processdate as TransactionProcessedDate
,tfs.Processdate as TransactionIssueDate
,case when tfs.AssumedIndicator='N' then 'Non-Admitted' when tfs.AssumedIndicator='Y' then 'Admitted' else 'Unknown' end as AssumedIndicator
,tfs.ProducerCode as ProducerId
, tfs.company  as [IssuingCompany]
,'USD' as [GrossPremiumCurrency]
,0.00 as [GrossPremiumAmount]
,NULL as [CoverageType]
,'United States' as [PremiumCountry]
,CustomerState as [PremiumSubdivision]
,NULL as [PremiumPostalCode]
,'USD' as [PremiumAllocationCurrency]
,NULL as [PremiumAllocationAmount]
,NULL as [PrgmAdmCommissionAmount]
,NULL as [PremiumAllocationSurcharges]
,NULL as [PremiumAllocationMiscTaxes]
,NULL as [PremiumAllocationPolicyFees]
,NULL as [PremiumAllocationMiscFees]
,NULL as [Surplus_Contribution]
,NULL as [FSLSO_FEE]
,NULL as [Brokerage_FEE]
,NULL as [Inspection_FEE]
,NULL as [MGA_Fee]
,NULL as [ReinsuranceDesignation]
,getdate() as [GETDATE]
,NULL as [EDW_BatchID]
,'Processed' as [Row_Status]
,tfs.[Error_Message]
,tfs.[Proccessed_Flag]
from vault.ThinFileStag tfs
left join DM_DataStandard.[Vault].ThinFileBillingFrequency tf on tf.InstallmentNumber=case when tfs.InstallmentNumber=2 then 1 else  tfs.InstallmentNumber end
where fileid=@FileID

END