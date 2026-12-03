-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Account


CREATE procedure VAULT.usp_Load_ThinFile_Account @FileID BigINT
as
 /*Exec [Vault].[usp_Load_ThinFile_Account] @FileID=100000*/

 BEGIN 

 /*Load Account*/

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

Select  FileId
,FileName
,REPLACE(AssuredCode,'VAULTA','') as InsuredId
,TransactionId as [GenericTransactionID]
,customer as InsuredName
,NULL as InsuredAddressLine1
,NULL as InsuredAddressLine2
,NULL as InsuredAddressLine3
,CustomerState as InsuredSubdivision
,NULL as InsuredCity
,NULL as InsuredPostalCode
,NULL as InsuredCounty
,'United States' as InsuredCountry
,NULL as InsuredEmail
,NULL as InsuredPhone
,NULL as InsuredFEIN
,getdate() as [Inserted_Date]
,getdate() as LastUpdatedDate
,NULL as [EDW_BatchID]
,'Processed' as [Row_Status]
,[Error_Message]
,[Proccessed_Flag]
from vault.ThinFileStag 
where FileId=@FileID

END


