-- Database: ETL
-- Schema: uwops
-- Procedure: usp_SendMailOnError


Create   Procedure uwops.usp_SendMailOnError
(
@ProjectName varchar(50),
@ProfileName varchar(50),
@RecipientNames varchar(1000),
@SubjectLine varchar(1000)
)

As

Begin

DECLARE @Xml NVARCHAR(MAX)
DECLARE @Body NVARCHAR(MAX)

If (@ProjectName = 'Hustle')
	Begin
		If Exists(Select Top 1 1 From uwops.SSIS_Build_Log With (Nolock) Where IsSent = 0 and Project_Name = @ProjectName)
		Begin

			SET @Xml = CAST(( SELECT [Package_Name] AS 'td','',[Machine_Name] AS 'td','', [Error_Description] AS 'td','', [Log_Date] AS 'td'
			FROM uwops.SSIS_Build_Log With (Nolock)
			Where IsSent = 0 and Project_Name = @ProjectName
			ORDER BY Log_Date
			FOR XML PATH('tr'), ELEMENTS ) AS NVARCHAR(MAX))

			SET @Body ='<html><body><H3>SSIS - Underwriting Operations</H3>
			<table border = 1> 
			<tr>
			<th style="text-align: center"> Package Name </th> <th style="text-align: center" width= "110px"> Machine Name </th> <th style="text-align: center"> Error Description </th> <th style="text-align: center"> Log Date </th></tr>'    
 
			SET @Body = @Body + @Xml +'</table></body></html>'

			EXEC msdb.dbo.sp_send_dbmail
			@profile_name = @ProfileName, -- replace with your SQL Database Mail Profile 
			@body = @Body,
			@body_format = 'HTML',
			@recipients = @RecipientNames, -- replace with your email address
			@subject = @SubjectLine;
	
		End			

	End

If (@ProjectName = 'Tinubu')
	Begin
		If Exists(Select Top 1 1 From uwops.SSIS_Build_Log With (Nolock) Where IsSent = 0 and Project_Name = @ProjectName)
		Begin

			SET @Xml = CAST(( SELECT [Package_Name] AS 'td','',[Machine_Name] AS 'td','', [Error_Description] AS 'td','', [Log_Date] AS 'td'
			FROM uwops.SSIS_Build_Log With (Nolock)
			Where IsSent = 0 and Project_Name = @ProjectName
			ORDER BY Log_Date
			FOR XML PATH('tr'), ELEMENTS ) AS NVARCHAR(MAX))

			SET @Body ='<html><body><H3>SSIS - Underwriting Operations</H3>
			<table border = 1> 
			<tr>
			<th style="text-align: center"> Package Name </th> <th style="text-align: center" width= "110px"> Machine Name </th> <th style="text-align: center"> Error Description </th> <th style="text-align: center"> Log Date </th></tr>'    
 
			SET @Body = @Body + @Xml +'</table></body></html>'

			EXEC msdb.dbo.sp_send_dbmail
			@profile_name = @ProfileName, -- replace with your SQL Database Mail Profile 
			@body = @Body,
			@body_format = 'HTML',
			@recipients = @RecipientNames, -- replace with your email address
			@subject = @SubjectLine;
	
		End

	End

End