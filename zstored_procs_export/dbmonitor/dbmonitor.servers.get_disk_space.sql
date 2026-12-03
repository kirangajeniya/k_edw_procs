-- Database: dbmonitor
-- Schema: servers
-- Procedure: get_disk_space


CREATE proc  [servers].[get_disk_space]
as

SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date revision:
	6/13/11

	purpose:
	retrieves disk space info
	
	special permissions/instructions:
	
	


*/




----------- VARIABLE DECLARATIONS -----------

DECLARE @vn_server_alias varchar(55)				-- holds the server alias name
DECLARE @vn_html_table  NVARCHAR(MAX)
DECLARE @vn_email_subject varchar(max)						-- email subject heading
declare @vn_email_recipients varchar(max)					-- email recipients
DECLARE @vn_log_event varchar(500)							-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)							-- todays date formatted 2011-06-01

DECLARE @vn_result INT
DECLARE @vn_object_fso INT
DECLARE @vn_drives INT 
DECLARE @vn_c_drive VARCHAR(13) 
DECLARE @vn_disk_size VARCHAR(50)
DECLARE @vn_space_free VARCHAR(50) 
DECLARE @vn_disk_label varchar(10)




----------- TEMP TABLE CREATIONS -----------

	-- for error handling
	declare @errors_table table  (
		error int
	)


CREATE TABLE #tmp_DriveSpace  
	(
	  drive_letter CHAR(1) not null
	, FreeSpace VARCHAR(10) not null

	 )

CREATE TABLE #tmp_DriveInfo
	(
	drive_letter CHAR(1)
	, TotalSpace bigint
	, FreeSpace bigint
	, Label varchar(10)
	)


Create Table #tmp_Report (
drive_letter varchar(5)
,Label varchar(55)
,FreeSpaceGB int
,UsedSpaceMB int
,TotalSpaceMB int
,PercentFree decimal(15,2)
)




----------- SET VARIABLES -----------

-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- this proc only needs to go to DBA
SET @vn_email_recipients = (SELECT email_address from msdb.dbo.sysoperators where Name = 'DB Admin Alerts Group')




----------- VARIABLE VALIDATION -----------



	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_email_recipients Invalid '
			GOTO ProcessFailed
		END
		

		
		
		-----------------------------------------------------
		
		

	-- add system disk information
	INSERT INTO #tmp_DriveSpace 
		EXEC master.dbo.xp_fixeddrives



		-- Iterate through drive letters.
		DECLARE  curdrive_letters CURSOR
			FOR SELECT drive_letter FROM #tmp_DriveSpace

		DECLARE @drive_letter char(1)
			OPEN curdrive_letters

		FETCH NEXT FROM curdrive_letters INTO @drive_letter
		WHILE (@@fetch_status <> -1)
		BEGIN
			IF (@@fetch_status <> -2)
			BEGIN

				 SET @vn_c_drive = 'GetDrive("' + @drive_letter + '")' 

					EXEC @vn_result = sp_OACreate 'Scripting.FileSystemObject', @vn_object_fso OUTPUT 

						IF @vn_result = 0  

							EXEC @vn_result = sp_OAMethod @vn_object_fso, @vn_c_drive, @vn_drives OUTPUT 

						IF @vn_result = 0  

							EXEC @vn_result = sp_OAGetProperty @vn_drives,'TotalSize', @vn_disk_size OUTPUT 

						IF @vn_result = 0  

							EXEC @vn_result = sp_OAGetProperty @vn_drives,'FreeSpace', @vn_space_free OUTPUT 

						IF @vn_result = 0  

							EXEC @vn_result = sp_OAGetProperty @vn_drives,'VolumeName', @vn_disk_label OUTPUT 

						IF @vn_result <> 0  
						

						
		 
							EXEC sp_OADestroy @vn_drives 
							EXEC sp_OADestroy @vn_object_fso 

					SET @vn_disk_size = (CONVERT(BIGINT,@vn_disk_size) / 1048576 )

					SET @vn_space_free = (CONVERT(BIGINT,@vn_space_free) / 1048576 )
					

					INSERT INTO #tmp_DriveInfo
						VALUES (@drive_letter, @vn_disk_size, @vn_space_free, @vn_disk_label)

			END
			FETCH NEXT FROM curdrive_letters INTO @drive_letter
		END

		CLOSE curdrive_letters
		DEALLOCATE curdrive_letters




-- Produce report.
		Insert #tmp_Report (drive_letter,Label,FreeSpaceGB,UsedSpaceMB,TotalSpaceMB,PercentFree)
			SELECT drive_letter
				, Label
				, FreeSpace/1024 AS [FreeSpace GB]
				, (TotalSpace - FreeSpace) AS [UsedSpace MB]
				, TotalSpace AS [TotalSpace MB]
				, (CAST(FreeSpace as float) / CAST(TotalSpace as float) * 100) AS [Percentage Free]
			FROM #tmp_DriveInfo


	

-- for email
SET @vn_html_table =
    N'<H1>Disk Space</H1>' +
    N'<table border="1">' +
    N'<tr><th>Drive</th> <th>Label</th> <th>Free Space GB</th> <th>Percent Free</th>' +
    CAST ( ( SELECT td = [drive_letter],       '',
                    td = [label], '',
                    td = [freespaceGB],       '',
					td = [percentFree],       ''
              FROM #tmp_Report
              FOR XML PATH('tr'), TYPE 
    ) AS NVARCHAR(MAX) ) +
  N'</table>' 



			-- show report
			select * from #tmp_Report

	


-- clean up
DROP TABLE #tmp_Report
DROP TABLE #tmp_DriveSpace
DROP TABLE #tmp_DriveInfo




-- send mail on failure	
ProcessFailed:																																		
if Exists(select * from @errors_table)	
	begin	
																																		
		set @vn_log_event = @@servername + ': ' + OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID) + ': ' + @vn_log_event + ' - '+ @vd_todays_date


		EXEC msdb.dbo.sp_send_dbmail 
								@recipients=@vn_email_recipients
								,@subject =@vn_log_event
								,@body = @vn_html_table
								,@body_format = 'HTML' ;																																	
	ENd
		

