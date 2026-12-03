-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Delete_EDWAudit_Message_Table


CREATE procedure vault.usp_Delete_EDWAudit_Message_Table
@minfileid bigint,
@maxfileid bigint
as
/*Exec vault.usp_Delete_EDWAudit_Message_Table @minfileid=811,@maxfileid=820*/
SET NOCOUNT ON
	SET XACT_ABORT ON

Declare @OneMonthOldDate date

Set @OneMonthOldDate= DateAdd(month, -1, Convert(date, GetDate()));
Declare @TransactionCount int
Declare @Totalrows int
Create Table #PurgeMessageFileids_EDWAudit
( 
id int identity(1,1) NOT NULL,
fileid int
)

 insert into #PurgeMessageFileids_EDWAudit
Select fileid  
     from AW_Src.vault.Message(nolock) 
	  where InsertedDate<@OneMonthOldDate 
	  and Type='EDW Audit'
	 and fileid between @minfileid and @maxfileid
Select @Totalrows= @@ROWCOUNT

set @TransactionCount=1


While (@TransactionCount<=@Totalrows)
Begin
 BEGIN TRANSACTION;

 Declare  @FileIDValue bigint

 select  @FileIDValue = fileid from #PurgeMessageFileids_EDWAudit where id=@TransactionCount

 delete from AW_src.vault.Message where fileid=@FileIDValue 

Set @TransactionCount=@TransactionCount+1
COmmit Transaction
END


