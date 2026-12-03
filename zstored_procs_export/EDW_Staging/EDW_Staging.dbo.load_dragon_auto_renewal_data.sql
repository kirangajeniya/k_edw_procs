-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: load_dragon_auto_renewal_data


CREATE proc [dbo].[load_dragon_auto_renewal_data]
as



DECLARE @vn_log_event varchar(500)	
DECLARE @looper int = 0
DECLARE @v_filename varchar(500)
DECLARE @sqlcmd_rename varchar(1000)
DECLARE @pscmd_saveas varchar(1000)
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

--SET @machine_name = 'AWNJPDW01'

SET @sqlcmd_dir =  'dir \\'+@machine_name+'\d$\dragonautorenewalload\ /b'


IF EXISTS (select * from edw_preprod.sys.tables where name = 'tmp_lookup_dragon_auto_renewal_kick_out')
drop table edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out

IF EXISTS (select * from edw_preprod.sys.tables where name = 'tmp_lookup_dragon_auto_renewal_goal_tracking2')
drop table edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2

IF EXISTS (select * from edw_preprod.sys.tables where name = 'tmp_lookup_dragon_auto_renewal')
drop table edw_preprod.dbo.tmp_lookup_dragon_auto_renewal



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

-- loading the Goal Tracking report (Submissions Count report.xls)
CREATE TABLE edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2(
	[PolicyNumber] [varchar](4000) NULL,
	[Subid] [varchar](4000) NULL,
	[EDWPolicy] [varchar](4000) NULL,
	[PolicyPremium] [varchar](4000) NULL,
	[AutoRenewal ] [varchar](4000) NULL,
	[Product] [varchar](4000) NULL,
	[EffectiveDate] [varchar](4000) NULL,
	[Type] [varchar](4000) NULL
) 

-- Loading dragon auto renewal ( submission count report.xls )
CREATE TABLE [EDW_PREPROD].[dbo].[tmp_lookup_dragon_auto_renewal](
	[expiring_count] varchar(4000) NULL,
	[expiring_total_premium] varchar(4000) NULL,
	[submission_count] varchar(4000) NULL,
	[submission_total_premium] varchar(4000) NULL,
	[bound_count] varchar(4000) NULL,
	[bound_total_premium] varchar(4000) NULL,
	[expiring_auto_renewal] varchar(4000) NULL,
	[submission_auto_renewal] varchar(4000) NULL,
	[bound_auto_renewal] varchar(4000) NULL,
	[subproduct] varchar(4000) NULL,
	[effective_date] varchar(4000) NULL
) 


-- Loading the Kickout Report - save as TAB delim (Auto renewal kickout renewal.xls)
CREATE TABLE edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out
(
	[dragon_policy_number] [varchar](4000) NULL,
	[subid] [varchar](4000) NULL,
	[edwpolicynumber] [varchar](4000) NULL,
	[account_number] [varchar](4000) NULL,
	[account_name] [varchar](4000) NULL,
	[state] [varchar](4000) NULL,
	[effective_date] [varchar](4000) NULL,
	[expiration_date] [varchar](4000) NULL,
	[policy_lines] [varchar](4000) NULL,
	[policy_premium] [varchar](4000) NULL,
	[genius_policy_number] [varchar](4000) NULL,
	[production_segment] [varchar](4000) NULL,
	[insurance_line] [varchar](4000) NULL,
	[primary_excess] [varchar](4000) NULL,
	[admitted_nonadmitted] [varchar](4000) NULL,
	[underwriter] [varchar](4000) NULL,
	[renewing_underwriter] [varchar](4000) NULL,
	[agency_name] [varchar](4000) NULL,
	[agency_int_name] [varchar](4000) NULL,
	[agency_state] [varchar](4000) NULL,
	[renewing_agency_name] [varchar](4000) NULL,
	[renewing_agency_int_name] [varchar](4000) NULL,
	[renewing_agency_state] [varchar](4000) NULL,
	[producer] [varchar](4000) NULL,
	[renewing_producer] [varchar](4000) NULL,
	[claims] [varchar](4000) NULL,
	[renewal_letter_default] [varchar](4000) NULL,
	[renewal_letter] [varchar](4000) NULL,
	[renewal_auto_quote] [varchar](4000) NULL,
	[renewal_ac_change] [varchar](4000) NULL,
	[renewal_uw_change] [varchar](4000) NULL,
	[renewal_auto_quote_yr] [varchar](4000) NULL,
	[non_qualify_reason_1] [varchar](4000) NULL,
	[non_qualify_reason_2] [varchar](4000) NULL,
	[non_qualify_reason_3] [varchar](4000) NULL,
	[non_qualify_reason_4] [varchar](4000) NULL,
	[non_qualify_reason_5] [varchar](4000) NULL,
	[non_qualify_reason_6] [varchar](4000) NULL,
	[non_qualify_reason_7] [varchar](4000) NULL,
	[non_qualify_reason_8] [varchar](4000) NULL,
	[non_qualify_reason_9] [varchar](4000) NULL,
	[non_qualify_reason_10] [varchar](75) NULL,
	[non_qualify_reason_11] [varchar](4000) NULL,
	[non_qualify_reason_12] [varchar](4000) NULL,
	[non_qualify_reason_13] [varchar](4000) NULL,
	[non_qualify_reason_14] [varchar](4000) NULL,
	[non_qualify_reason_15] [varchar](4000) NULL,
	[non_qualify_reason_16] [varchar](4000) NULL,
	[non_qualify_reason_17] [varchar](4000) NULL,
	[non_qualify_reason_18] [varchar](4000) NULL,
	[non_qualify_reason_19] [varchar](4000) NULL,
	[non_qualify_reason_20] [varchar](4000) NULL
)


-- prepare for new data
truncate table edw_preprod.dbo.lookup_dragon_auto_renewal_goal_tracking
truncate table edw_preprod.dbo.lookup_dragon_auto_renewal
truncate table edw_preprod.dbo.lookup_dragon_auto_renewal_kick_out


-- dump directory into table
INSERT #tmp_files ([FILEname])
exec xp_cmdshell @sqlcmd_dir


-- clean table, we only want the actual files to load
--DELETE FROM #tmp_files where [FILEname] not like '%auto renewal%.xls%'
DELETE from #tmp_files where [FILEname] is null

-- for cleanliness, change the file name to a shortname & make sure either CSV or TAB delim is used
-- youll need to manually load a new file to see which one will work before configuring here
UPDATE #tmp_files set FileShortName = CASE 
											WHEN [FILEname] LIKE '%submission%' THEN 'count'
											WHEN [FILEname] LIKE '%kick out%' THEN 'kickout'
											WHEN [FILEname] LIKE '%detail report%' THEN 'detail'
										end
					 ,FileType = CASE 
											WHEN [FILEname] LIKE '%submission%' THEN 'csv'
											WHEN [FILEname] LIKE '%kick out%' THEN 'txt'
											WHEN [FILEname] LIKE '%detail report%' THEN 'txt'
										end
										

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
	
					SET @sqlcmd_rename = 'ren d:\DragonAutoRenewalLoad\"'+@v_filename+'" '+@v_renamedfile_name+'.xls' -- rename file
					SET @v_file_location = 'd:\dragonautorenewalload\'+@v_renamedfile_name+'.xls' -- set location for powershell
					SET @v_converted_file = 'd:\dragonautorenewalload\'+@v_renamedfile_name+'.'+@v_file_type -- set powershell save as command
					SET @pscmd_saveas = 'sqlps c:\powershell\convert_xls_file.ps1 -filelocation "'+@v_file_location+'" -tofile "'+@v_converted_file+'" -newfiletype  "'+@v_file_type+'"'
					

			exec xp_cmdshell @sqlcmd_rename
			exec xp_cmdshell @pscmd_saveas
			
			
		SET @looper = @looper + 1
	
	END

 



/*
BCP tags:

-T trusted connection
-c uses character data types with Tab delim and \r\n newline character row terminator
-F tells us which row to start on
-q uses SET Quoted Identifiers ON

*/
 



truncate table edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2

-- loading the Goal Tracking report (Submissions Count report.xls)
exec xp_cmdshell 'bcp edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2 IN d:\dragonautorenewalload\detail.txt -T  -c -F 2 -q '

	IF (select COUNT(*) from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in tmp_lookup_dragon_auto_renewal_goal_tracking2'
		GOTO processfailed
	END



insert edw_preprod.dbo.lookup_dragon_auto_renewal_goal_tracking (Subid, PolicyPremium, PolicyNumber, EDWPolicy, AutoRenewal , Product, EffectiveDate, Type)
select Subid, REPLACE(REPLACE(REPLACE(REPLACE(PolicyPremium,'$',''),',',''),'.',''),'"',''), PolicyNumber, EDWPolicy, AutoRenewal , Product, EffectiveDate, Type
from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_goal_tracking2


	IF (select COUNT(*) from edw_preprod.dbo.lookup_dragon_auto_renewal_goal_tracking) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in lookup_dragon_auto_renewal_goal_tracking'
		GOTO processfailed
	END








-- Loading the Kickout Report - save as TAB delim (Auto renewal kickout renewal.xls)
exec xp_cmdshell 'bcp edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out IN d:\dragonautorenewalload\kickout.txt -T  -c -F 2 -q'

	IF (select COUNT(*) from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in tmp_lookup_dragon_auto_renewal_kick_out'
		GOTO processfailed
	END


-- remove unwanted chars
UPDATE edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out 
	set account_name = REPLACE(account_name,'"','')
		,agency_name = REPLACE(agency_name,'"','')
		,agency_int_name = REPLACE(agency_int_name,'"','')
		,renewing_agency_name = REPLACE(renewing_agency_name,'"','')
		,renewing_agency_int_name = REPLACE(renewing_agency_int_name,'"','')
		
		

insert edw_preprod.dbo.lookup_dragon_auto_renewal_kick_out (dragon_policy_number, subid, edwpolicynumber, account_number, account_name, state, effective_date, expiration_date, policy_lines, policy_premium, genius_policy_number, production_segment, insurance_line, primary_excess, admitted_nonadmitted, underwriter, renewing_underwriter, agency_name, agency_int_name, agency_state, renewing_agency_name, renewing_agency_int_name, renewing_agency_state, producer, renewing_producer, claims, renewal_letter_default, renewal_letter, renewal_auto_quote, renewal_ac_change, renewal_uw_change, renewal_auto_quote_yr, non_qualify_reason_1, non_qualify_reason_2, non_qualify_reason_3, non_qualify_reason_4, non_qualify_reason_5, non_qualify_reason_6, non_qualify_reason_7, non_qualify_reason_8, non_qualify_reason_9, non_qualify_reason_10, non_qualify_reason_11, non_qualify_reason_12, non_qualify_reason_13, non_qualify_reason_14, non_qualify_reason_15, non_qualify_reason_16, non_qualify_reason_17, non_qualify_reason_18, non_qualify_reason_19, non_qualify_reason_20)
select dragon_policy_number, subid, edwpolicynumber, account_number, account_name, state, effective_date, expiration_date, policy_lines, policy_premium, genius_policy_number, production_segment, insurance_line, primary_excess, admitted_nonadmitted, underwriter, renewing_underwriter, agency_name, agency_int_name, agency_state, renewing_agency_name, renewing_agency_int_name, renewing_agency_state, producer, renewing_producer, claims, renewal_letter_default, renewal_letter, renewal_auto_quote, renewal_ac_change, renewal_uw_change, renewal_auto_quote_yr, non_qualify_reason_1, non_qualify_reason_2, non_qualify_reason_3, non_qualify_reason_4, non_qualify_reason_5, non_qualify_reason_6, non_qualify_reason_7, non_qualify_reason_8, non_qualify_reason_9, non_qualify_reason_10, non_qualify_reason_11, non_qualify_reason_12, non_qualify_reason_13, non_qualify_reason_14, non_qualify_reason_15, non_qualify_reason_16, non_qualify_reason_17, non_qualify_reason_18, non_qualify_reason_19, non_qualify_reason_20
from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal_kick_out



	IF (select COUNT(*) from edw_preprod.dbo.lookup_dragon_auto_renewal_kick_out) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in lookup_dragon_auto_renewal_kick_out'
		GOTO processfailed
	END


-- Loading dragon auto renewal ( submission count report.xls )
exec xp_cmdshell 'bcp edw_preprod.dbo.tmp_lookup_dragon_auto_renewal IN d:\dragonautorenewalload\count.csv -T  -c -t, -F 2'


	IF (select COUNT(*) from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in tmp_lookup_dragon_auto_renewal'
		GOTO processfailed
	END




insert edw_preprod.dbo.lookup_dragon_auto_renewal (expiring_count, expiring_total_premium, submission_count, submission_total_premium, bound_count, bound_total_premium, expiring_auto_renewal, submission_auto_renewal, bound_auto_renewal, subproduct, effective_date)
select expiring_count, expiring_total_premium, submission_count, submission_total_premium, bound_count, bound_total_premium, expiring_auto_renewal, submission_auto_renewal, bound_auto_renewal, subproduct, effective_date
from edw_preprod.dbo.tmp_lookup_dragon_auto_renewal



	IF (select COUNT(*) from edw_preprod.dbo.lookup_dragon_auto_renewal) = 0
	BEGIN
		insert @errors_table select 1
		SET @vn_log_event = 'missing data in lookup_dragon_auto_renewal'
		GOTO processfailed
	END





-- clean up
drop table #tmp_files




ProcessFailed:																																		
if Exists(select * from @errors_table)	
	begin

		SELECT 'There was a problem: ' + @vn_log_event

	END


/*

-- these need to run from UAT or PROD because DEV will not have access to UAT / PROD -strucutre must match to the Tee
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal" -destserver "dw-uat\uat"'
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal_goal_tracking" -destserver "dw-uat\uat"'
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal_kick_out" -destserver "dw-uat\uat"'

EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal" -destserver "dw"'
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal_goal_tracking" -destserver "dw"'
EXEC xp_cmdshell 'SQLPS C:\powershell\tablecopy.ps1 -srcserver "dw-devb" -srcdatabase "edw_preprod" -truncate -srctable "dbo.lookup_dragon_auto_renewal_kick_out" -destserver "dw"'

SELECT top 5 * FROM edw_preprod.dbo.lookup_dragon_auto_renewal
SELECT top 5 *  FROM edw_preprod.dbo.lookup_dragon_auto_renewal_goal_tracking 
SELECT top 5 *  FROM EDW_PREPROD.dbo.lookup_dragon_auto_renewal_kick_out


*/

