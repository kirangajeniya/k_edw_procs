-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Producer_Contact


CREATE procedure VAULT.usp_Load_ThinFile_Producer_Contact @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_Producer_Contact @FileID=100000*/
BEGIN 
/* Load Producer_Contact*/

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

Select FileId as FileId
,FileName as FileName
,TransactionId as [GenericTransactionID]/*Check with Sekhar*/
,ProducerCode as [ProducerId]
,ProducerName as [ProducerName]
,NULL as [ProducerNameGroup]
,NULL as [ProducerAddressLine1]
,NULL as [ProducerAddressLine2]
,NULL as [ProducerCity]
,NULL as [ProducerState]
,NULL as [ProducerZipCode]
,NULL as [ProducerZip4Code]
,NULL as [ProducerPhone]
,NULL as [ProducerFax]
,NULL as [ProducerEmail]
,NULL as [ProducerType]
,NULL as [Producer_dist_Designation]
,NULL as [Agency_SL_License]
,NULL as [Partner_Type]
,NULL as [ProducerInternalName]
,NULL as [ProducerZone]
,NULL as [ProducerCountry]
,NULL as [ProducerManager]
,getdate() as [LastUpdatedDate]
,getdate() as [Inserted_Date]
,NULL as [EDW_BatchId]
,'Processed' as [Row_Status]
, [Error_Message]
, [Proccessed_Flag]
from [Vault].[ThinFileStag]
where fileid=@FileID

END