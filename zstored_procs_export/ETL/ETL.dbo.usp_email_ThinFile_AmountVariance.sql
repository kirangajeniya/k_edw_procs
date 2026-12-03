-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_ThinFile_AmountVariance


CREATE  PROCEDURE [dbo].[usp_email_ThinFile_AmountVariance]
@FileId int
/* Exec [dbo].[usp_email_ThinFile_AmountVariance] @FileId=100000*/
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
		select a.TransactionId,isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0) as VarianceAmount
		from
		(
		select  TransactionID,FileName,FILEid,sum(cast(TotalPremium as decimal)) as SourceCoverageNetChangeAmount
		from  AW_SRC.[Vault].[ThinFileStag]
		where FILEid=  '+cast(@FileId as nvarchar(50))+
		'  group by TransactionID,FileName,FILEid
		) a 
		Full outer join
		(
		select TransactionID,FileName,FILEid,sum([CoverageCurrentTermAmount]) as TargetCoverageNetChangeAmount
		from 
		 AW_SRC.[Vault].[Coveragetrx]
		 where
		FILEid= '+cast(@FileId as nvarchar(50))+'
		 and 
		 CoverageName in 
		 (
		 ''VTFinalHurricanePremium''
		,''VTBaseOtherWindPremium''	
		,''VTWindPremiumPolicy''	
		,''VTAOPPremium''
		,''VTBasePremium1Location''
		,''VTOptionalCoveragePremium''
		,''VTLUXPolicyPremium''	
		,''VTPersonalLiability''
		,''OptionalCoverages''
		,''PolicyPremium''
		,''VT HomeWorks''
		,''VT Home Cyber Protection Coverage''
		)
		 group by TransactionID,FileName,FILEid
		 ) b on a.TransactionID=b.TransactionID and a.FileName=b.FileName and a.FILEid=b.FILEid
		 where abs((isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0)))>1'
		 print @Variancequery
		/* Excute above query*/
		exec sp_executesql @Variancequery

		SET @ROWCOUNT=@@ROWCOUNT
		--/* Get the RowCOunt*/
		--select @@ROWCOUNT
		
	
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
			SET @subject = 'Vault ThinFile Premium Load variance audit ' + @@SERVERNAME;
		    SELECT @X = ' MISMATCH BETWEEN TOTAL PREMIUM AND COVERAGE BUCKETS'+ CHAR(13)+CHAR(10)+@html
			EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
						 @recipients = @recipientlist,
						 @subject = @subject, @body = @X , @body_format = 'HTML',
						 @query_no_truncate = 1, @attach_query_result_as_file = 0;

END

		ELSE
			BEGIN
			 
		SET @subject = 'Vault ThinFile Premium Load variance audit ' + @@SERVERNAME;
                SELECT @X = ' ThinFile Premium amounts audit has been succeeded. '+ 'All the rows for the month of ' + @current_partition_month + '  have been processed'

				 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
                    @recipients = @recipientlist,
                    @subject = @subject, @body = @X , @body_format = 'TEXT',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0

			END


SET NOCOUNT ON; 
   
    BEGIN

	          Declare @GrandTotalvariancequery NVARCHAR(MAX)
              set    @Variancequery = N'
select a.TransactionId,isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0) as VarianceAmount
			from
			(
			select  TransactionID,FileName,FILEid,sum(cast(GrandTotalProceeds as decimal)) as SourceCoverageNetChangeAmount
			from  AW_SRC.[Vault].[ThinFileStag]
			where  FILEid=  '+cast(@FileId as nvarchar(50))+
			'  group by TransactionID,FileName,FILEid
			) a 
			Full outer join
			(
			select TransactionID,FileName,FILEid,sum([CoverageCurrentTermAmount]) as TargetCoverageNetChangeAmount
			from 
			 AW_SRC.[Vault].[Coveragetrx]
			 where
			FILEid= '+cast(@FileId as nvarchar(50))+'
			 and 
			 CoverageName in 
			 (
			 ''VTFinalHurricanePremium''
			,''VTBaseOtherWindPremium''	
			,''VTWindPremiumPolicy''	
			,''VTAOPPremium''
			,''VTBasePremium1Location''
			,''VTOptionalCoveragePremium''
			,''VTLUXPolicyPremium''	
			,''VTPersonalLiability''			
			,''VT HomeWorks''
			,''VT Home Cyber Protection Coverage''
			,''OptionalCoverages''
			,''PolicyPremium''
			,''SurplusContribution''
			,''MgaFee''
			,''InspectionFee''
			,''StateFees''
			,''SurplusLinesTax''
			)
			 group by TransactionID,FileName,FILEid
			 ) b on a.TransactionID=b.TransactionID and a.FileName=b.FileName and a.FILEid=b.FILEid
			 where abs((isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0)))>1'
			 print @GrandTotalvariancequery
 		/* Excute above query*/
		exec sp_executesql @GrandTotalvariancequery

		SET @ROWCOUNT=@@ROWCOUNT
		--/* Get the RowCOunt*/
		--select @@ROWCOUNT
		

 DECLARE @html1 NVARCHAR(MAX);
 DECLARE @subject1 NVARCHAR(200);
 Declare @X1 nvarchar(max)	

		IF @ROWCOUNT>=1
	--	PRINT @ROWCOUNT
			BEGIN
			 EXEC spQueryToHtmlTable @html = @html1 OUTPUT,
						  @query =  @GrandTotalvariancequery,
							@orderBy = N'ORDER BY 1'
							print 'html='+@html1
 			

                SET @subject1 = 'Vault ThinFile Grand Totals Load variance audit ' + @@SERVERNAME;
                SELECT @X1 = ' MISMATCH BETWEEN GrandTotal AND [Coverage,Fees] BUCKETS'+ CHAR(13)+CHAR(10)+@html1
				

					 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
					@recipients = @recipientlist,
                    @subject = @subject1, @body = @X1 , @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0
            END

			ELSE
			BEGIN
			  EXEC spQueryToHtmlTable @html = @html1 OUTPUT,
						  @query =  @GrandTotalvariancequery,
							@orderBy = N'ORDER BY 1'
							print 'html='+@html1
 			

                SET @subject1 = 'Vault ThinFile Grand Totals Load variance audit ' + @@SERVERNAME;
                SELECT @X1 = ' ThinFile Grand Total amounts audit has been succeeded. '+ CHAR(13)+CHAR(10)+' All the rows for the month of ' + @current_partition_month + '  have been processed'
				

					 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
					@recipients = @recipientlist,
                    @subject = @subject1, @body = @X1 , @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0
			END
end
            END