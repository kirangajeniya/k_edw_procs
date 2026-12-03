-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: load_iso_zip_data


create proc [dbo].[load_iso_zip_data]
as


DECLARE @vn_log_event varchar(500)	
DECLARE @looper int = 0
DECLARE @v_filename varchar(500)
DECLARE @sqlcmd varchar(1500)
DECLARE @machine_name varchar(50) 
DECLARE @sqlcmd_dir varchar(500)  
DECLARE @v_file_location varchar(500)
DECLARE @v_converted_file varchar(500)
DECLARE @v_renamedfile_name varchar(50)
DECLARE @v_file_type varchar(10)

SET @machine_name = ( select CASE WHEN @@SERVERNAME LIKE '%\%' THEN SUBSTRING(@@SERVERNAME,1,charindex('\',@@SERVERNAME)-1) ELSE @@SERVERNAME end )

IF @machine_name = 'AWNJCDW01_OLD'
begin
	SET @machine_name = 'AWNJPDW01'
end


SET @sqlcmd_dir =  'dir \\'+@machine_name+'\d$\iso_zips\ /b'


IF EXISTS (select * from edw_preprod.sys.tables where name = 'tmp_LOOKUP_STAT_COMMAUTO_ZIP')
drop table edw_preprod.dbo.tmp_LOOKUP_STAT_COMMAUTO_ZIP



	-- for error handling
	declare @errors_table table  (
		error int
	)
 
-- table will hold the names of the XLS files from the DIR command 
create table #tmp_files 
( row_id int identity
,[FILEname] varchar(500)
,FileShortName varchar(25)
,FileType varchar(50)
)

-- loading the iso zips txt files
CREATE TABLE edw_preprod.dbo.tmp_LOOKUP_STAT_COMMAUTO_ZIP(
	[statecode] [varchar](50) NULL,
	[zipcode] [varchar](50) NULL,
	[reccnt] [varchar](50) NULL,
	[comm_terr] [varchar](50) NULL,
	[pct] [varchar](50) NULL
) 


-- prepare for new data
truncate table edw_preprod.dbo.LOOKUP_STAT_COMMAUTO_ZIP  



-- dump directory into table
INSERT #tmp_files ([FILEname])
exec xp_cmdshell @sqlcmd_dir


-- clean table, we only want the actual files to load
DELETE FROM #tmp_files where [FILEname] not like '%ZIP%'
DELETE from #tmp_files where [FILEname] is null



-- rename  & convert each file from XLS to csv / tab delim using powershell and excel com objects
-- in order for the com object to work, excel must be installed on the server
IF (select COUNT(*) from #tmp_files) = 0
BEGIN
	insert @errors_table select 1
	SET @vn_log_event = 'missing data in #tmp_files'
	GOTO processfailed
END




WHILE @looper <= (select COUNT(*) from #tmp_files)
	BEGIN
	
		SELECT  @v_filename= [FILEname], @v_renamedfile_name = FileShortName, @v_file_type = FileType from #tmp_files where row_id = @looper
	
					SET @v_file_location = 'd:\iso_zips\'+@v_filename -- set location for powershell
					SET @sqlcmd = 'bcp edw_preprod.dbo.tmp_LOOKUP_STAT_COMMAUTO_ZIP IN '+@v_file_location +' -T  -F 2 -c -q '


		exec xp_cmdshell @sqlcmd
			
 

			
		SET @looper = @looper + 1
	
	END

  

/*
BCP tags:

-T trusted connection
-c uses character data types with Tab delim and \r\n newline character row terminator
-F tells us which row to start on
-q uses SET Quoted Identifiers ON

*/
 
 


	IF (select COUNT(*) from edw_preprod.dbo.tmp_LOOKUP_STAT_COMMAUTO_ZIP) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in tmp_LOOKUP_STAT_COMMAUTO_ZIP'
		GOTO processfailed
	END



insert edw_preprod.dbo.LOOKUP_STAT_COMMAUTO_ZIP (statecode,zipcode,reccnt,comm_terr,pct)
select statecode,zipcode,reccnt,comm_terr,pct
from edw_preprod.dbo.tmp_LOOKUP_STAT_COMMAUTO_ZIP





-- clean up
drop table #tmp_files




ProcessFailed:																																		
if Exists(select * from @errors_table)	
	begin

		SELECT 'There was a problem: ' + @vn_log_event

	END


/*

-- these need to run from UAT or PROD because DEV will not have access to UAT / PROD -strucutre must match to the Tee
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.LOOKUP_STAT_COMMAUTO_ZIP" -destserver "dw-uat\uat"'

EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.LOOKUP_STAT_COMMAUTO_ZIP" -destserver "dw"'

SELECT top 5 * FROM edw_preprod.dbo.LOOKUP_STAT_COMMAUTO_ZIP 





*/

