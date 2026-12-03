-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Producer


CREATE procedure VAULT.usp_Load_ThinFile_Producer @FileID BigINT
as
/*Exec VAULT.usp_Load_ThinFile_Producer @FileID=100000*/
BEGIN 
/* Load Producer*/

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
select 
FileId as FileId
,FileName as FileName
,TransactionId as [GenericTransactionID]
,ProducerCode  as [ProducerId]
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
,getdate() as [inserted_date]
,NULL as [EDW_BatchID]
,'Processed' as [Row_Status]
,[Error_Message]
,[Proccessed_Flag]
from [Vault].[ThinFileStag]
where fileid=@FileID


/*Update Producer details from the corresponding maximum transaction details*/

/*Retrieve Corresponding details of maximum GenericTransactionID for each producerid and ProducerName combination*/
select 
a.producerid
,a.GenericTransactionID
,a.ProducerName
,a.ProducerAddressLine1
,a.ProducerAddressLine2
,a.ProducerCity
,a.ProducerCountry
,a.ProducerState
,a.ProducerZip4Code
,a.ProducerEmail
,a.ProducerType
,a.Agency_SL_License
,a.Partner_Type
into #max_transactionid_details
from (
select producerid,GenericTransactionID,
ProducerName
,ProducerAddressLine1
,ProducerAddressLine2
,ProducerCity
,ProducerCountry
,ProducerState
,ProducerZip4Code,
ProducerEmail,
ProducerType,
Agency_SL_License
,Partner_Type
from vault.Producer
where Row_Status='Processed'
) a 
join
(
SELECT MAX(GenericTransactionID) AS TransactionID,producerid,ProducerName
FROM vault.Producer 
where fileid<@FileID and  Row_Status='Processed'
GROUP BY producerid,ProducerName
) b on a.producerid=b.ProducerId and a.ProducerName=b.ProducerName and a.GenericTransactionID=b.TransactionID


/*Update Producer details from above result set for current fileid producerid's if they are not matching*/

update tgt
set 
 tgt.ProducerAddressLine1=src.ProducerAddressLine1
,tgt.ProducerAddressLine2=src.ProducerAddressLine2
,tgt.ProducerCity=src.ProducerCity
,tgt.ProducerCountry=src.ProducerCountry
,tgt.ProducerState=src.ProducerState
,tgt.ProducerZip4Code=src.ProducerZip4Code
,tgt.ProducerEmail=src.ProducerEmail
,tgt.ProducerType=src.ProducerType
,tgt.Agency_SL_License=src.Agency_SL_License
,tgt.Partner_Type=src.Partner_Type
from (select * from vault.Producer where fileid=@FileID)  tgt
join #max_transactionid_details src
on src.ProducerId=tgt.ProducerId and src.ProducerName=tgt.ProducerName

/*Update Producer_contact details from above result set for current fileid producerid's if they are not matching*/
update tgt
set 
 tgt.ProducerAddressLine1=src.ProducerAddressLine1
,tgt.ProducerAddressLine2=src.ProducerAddressLine2
,tgt.ProducerCity=src.ProducerCity
,tgt.ProducerCountry=src.ProducerCountry
,tgt.ProducerState=src.ProducerState
,tgt.ProducerZip4Code=src.ProducerZip4Code
,tgt.ProducerEmail=src.ProducerEmail
,tgt.ProducerType=src.ProducerType
,tgt.Agency_SL_License=src.Agency_SL_License
,tgt.Partner_Type=src.Partner_Type
from (select * from vault.Producer_Contact where fileid=@FileID)  tgt
join #max_transactionid_details src
on src.ProducerId=tgt.ProducerId and src.ProducerName=tgt.ProducerName

END

