-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_ThinFileStag_ErrorTransactions


CREATE  PROCEDURE [dbo].[usp_email_ThinFileStag_ErrorTransactions]
@FileId int
/* Exec [dbo].[usp_email_ThinFileStag_ErrorTransactions] @FileId=100000*/
AS
/* get current_partition_date's month*/

declare @current_partition_date datetime
declare @current_partition_month varchar(20) 
set @current_partition_date= (SELECT TOP 1   current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
set @current_partition_month=  DATENAME(month, @current_partition_date)
declare @recipientlist nvarchar(500)

if @@SERVERNAME='AWNJPEDWSQL01'
begin 
set @recipientlist= 'satish.Chappidi@awacservices.com;Sekhar.Mandava@awacservices.com;Kymian.Ding@vault.insurance;Lizette.Padron@awacservices.com'
end
else
begin
set @recipientlist= 'satish.Chappidi@awacservices.com;Sekhar.Mandava@awacservices.com'
end

declare @ROWCOUNT INT

    SET NOCOUNT ON; 
   
    BEGIN

Declare @Variancequery NVARCHAR(MAX)
                set    @Variancequery = N'
select TransactionId, [ERROR_MESSAGE] from AW_SRC.vault.[ThinFileStag]
where [ERROR_MESSAGE]<>''''
and FILEid=  '+cast(@FileId as nvarchar(50)) 

	/* Excute above query*/
exec sp_executesql @Variancequery

	SET @ROWCOUNT=@@ROWCOUNT

 DECLARE @html NVARCHAR(MAX);
 DECLARE @subject NVARCHAR(200);
 Declare @X nvarchar(max)

 IF @ROWCOUNT>=1
	--	PRINT @ROWCOUNT
BEGIN	
  EXEC spQueryToHtmlTable @html = @html OUTPUT,
						  @query =  @Variancequery,
							@orderBy = N'ORDER BY 1'
							print 'html='+@html
                SET @subject = 'Vault ThinFileStage Error Transactions ' + @@SERVERNAME;
                SELECT @X = ' Error Transactions in ThinFileStag table'+ CHAR(13)+CHAR(10)+@html
				
	
	 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
				 @recipients = @recipientlist,
                    @subject = @subject, @body = @X , @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0
END
Else 
Begin 
 SET @subject = 'Vault ThinFileStage Error Transactions ' + @@SERVERNAME;
                SELECT @X = ' There are no Error Transactions'+ CHAR(13)+CHAR(10)+ ' for the month of ' + @current_partition_month 
				
	
	 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
				 @recipients = @recipientlist,
                    @subject = @subject, @body = @X , @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0
END

            END