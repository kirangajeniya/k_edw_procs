-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_Daily_Stats_And_Warnings


CREATE  PROCEDURE [dbo].[usp_load_OFAC_Daily_Stats_And_Warnings] 

AS

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF
DECLARE @vs_process_name VARCHAR(100),
    @vn_last_processed_event_id BIGINT,
    @vn_max_event_id BIGINT,
    @vdt_process_start_datetime DATETIME,

    @vdt_process_end_datetime DATETIME,
    @vn_rows_processed BIGINT,
    @vdt_data_datetime DATETIME,
    @vs_user_message VARCHAR(8000),
    @vn_error INT,
    @vn_error_severity INT,
    @vn_error_state INT,
    @vs_object_name VARCHAR(50),
	@PrevReportRunId int = (select max(StatReportRunId) from [EDW_PREPROD].[dbo].[OFAC_STATS_Warnings] );

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	Begin Transaction;

IF (@PrevReportRunId IS NULL) 
BEGIN
	SET @PrevReportRunId = 0	--for first time
END
declare @CurrReportRunId int = @PrevReportRunId + 1

-----Deleting the older data
Delete from dbo.OFAC_STATS_Warnings where isDeleted = 1 ;
Delete from dbo.OFAC_STATS_Warnings where [DATECREATED] < GETUTCDATE()-180;

-------------Base SourceSystem and EntityTypes processed lookup table for Compliance Link
IF OBJECT_ID('tempdb..[#temp_CL_Stat_Base_SS_ED]') IS NOT NULL DROP TABLE #temp_CL_Stat_Base_SS_ED
CREATE TABLE #temp_CL_Stat_Base_SS_ED (
	Id				tinyint,
	SourceSystem	varchar(255),
	EntityType		varchar(255)
)

insert into #temp_CL_Stat_Base_SS_ED (Id, SourceSystem, EntityType)
values
(1, 'DRAGON', 'ASSURED'),
(2, 'DRAGON', 'BROKER'),
---
(3, 'GENIUS', 'ASSURED'),
(4, 'GENIUS', 'BROKER'),
(5, 'GENIUS', 'CLAIMANT'),
(6, 'GENIUS', 'PAYEE'),
---
(7, 'OPENBOX', 'ASSURED'),
(8, 'OPENBOX', 'BROKER'),
(9, 'OPENBOX', 'CLAIMANT'),	----Known issue of no claimant information available for openbox
(10, 'OPENBOX', 'PAYEE'),
---
(11, 'WEBSURE', 'ASSURED'),
(12, 'WEBSURE', 'BROKER'),
(13, 'WEBSURE', 'CLAIMANT'),
(14, 'WEBSURE', 'PAYEE'),
---
(15, 'PREMIUM', 'ASSURED'),
(16, 'PREMIUM', 'BROKER'),
(17, 'PREMIUM', 'CLAIMANT'),
(18, 'PREMIUM', 'PAYEE'),
---
(19, 'TIRS', 'ASSURED'),
(20, 'TIRS', 'BROKER'),
(21, 'TIRS', 'CLAIMANT'),
(22, 'TIRS', 'PAYEE'),
---
(23, 'RULEBOOK', 'ASSURED'),
(24, 'RULEBOOK', 'BROKER'),
---
(25, 'IVOS', 'CLAIMANT'),
(26, 'IVOS', 'PAYEE'),
---
(27, 'EBAO', 'CLAIMANT'),
(28, 'EBAO', 'PAYEE'),
---
(29, 'VIPR', 'ASSURED'),
(30, 'VIPR', 'CLAIMANT'),
---
(31, 'SUN', 'VENDOR')



--------------------------Row Count processed Temp Table - Main Output Table
IF OBJECT_ID('tempdb..[#temp_CL_Stat_SS_ED]') IS NOT NULL DROP TABLE #temp_CL_Stat_SS_ED
CREATE TABLE #temp_CL_Stat_SS_ED (
	[StatReportRunId] [int] NULL,
	[StatReportRunDate] [date] NULL,
	Report_Category	varchar(1000),
	Id				tinyint,
	SourceSystem	varchar(255),
	EntityType		varchar(255),
	IsActive		varchar(10),
	IsCurrent		varchar(10),
	FeedName		varchar(255),
	Row_Count_1		int default 0,
	Row_Count_2		int default 0,
	Comment			varchar(1000)
)




----Interim Temp table used in queries below
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DROP TABLE #CL_Stat_temp1
CREATE TABLE #CL_Stat_temp1 (
	Report_Category	varchar(1000),
	Id				tinyint,
	SourceSystem	varchar(255),
	EntityType		varchar(255),
	IsActive		varchar(10),
	IsCurrent		varchar(10),
	FeedName		varchar(255),
	Row_Count_1		int,
	Row_Count_2		int,
	Comment			varchar(1000)	
)

---------------------Report Run Date & Time
insert into #temp_CL_Stat_SS_ED (Report_Category) values ('B - ********************************************************')	---separator

---------------------Category #1 = C - Daily Rows Processed Count

insert into #temp_CL_Stat_SS_ED(Report_Category, Id, SourceSystem, EntityType)
select 'C - Daily Rows Processed Count ', Id, SourceSystem, EntityType 
from #temp_CL_Stat_Base_SS_ED
order by Id

------Update Rows Processed Counts for Assured and Broker
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, EntityType, Row_Count_1, Row_Count_2)
SELECT SourceSystem, EntityDescription, COUNT(distinct [Code]), COUNT(distinct PolicyNumber) 
FROM EDW_PREPROD.DBO.OFAC_Unified_Detail_Temp ofut (nolock)
WHERE EntityDescription IN ('Assured', 'Broker') and isnull([Code],'') not in ('', 'Uncoded') 
GROUP BY SourceSystem, EntityDescription

update t
set 
	t.Row_Count_1 = ofut.Row_Count_1, 
	t.Row_Count_2 = ofut.Row_Count_2
from 
	#temp_CL_Stat_SS_ED t
	inner join #CL_Stat_temp1 ofut (nolock) 
		on (ofut.SourceSystem = t.SourceSystem collate SQL_Latin1_General_CP1_CI_AS and ofut.EntityType = t.EntityType collate SQL_Latin1_General_CP1_CI_AS)

------Update Rows Processed Counts for Claimant and Payee
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, EntityType, Row_Count_1, Row_Count_2)
SELECT SourceSystem, EntityDescription, COUNT(distinct [Code]), COUNT(distinct ClaimReferenceNumber)
FROM EDW_PREPROD.DBO.OFAC_Unified_Detail_Temp ofut (nolock)
WHERE EntityDescription IN ('Claimant', 'Payee') and isnull([Code],'') not in ('', 'Uncoded') 
GROUP BY SourceSystem, EntityDescription

update t
set 
	t.Row_Count_1 = ofut.Row_Count_1, 
	t.Row_Count_2 = ofut.Row_Count_2
from 
	#temp_CL_Stat_SS_ED t
	inner join #CL_Stat_temp1 ofut (nolock) 
		on (ofut.SourceSystem = t.SourceSystem collate SQL_Latin1_General_CP1_CI_AS and ofut.EntityType = t.EntityType collate SQL_Latin1_General_CP1_CI_AS)

------Update Rows Processed Counts for Vendor
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, Row_Count_1)
SELECT SourceSystem, COUNT(distinct [Code])
FROM EDW_PREPROD.DBO.OFAC_Unified_Detail_Temp ofut (nolock)
WHERE SourceSystem = 'SUN'
GROUP BY SourceSystem

update t
set 
	t.Row_Count_1 = ofut.Row_Count_1
from 
	#temp_CL_Stat_SS_ED t
	inner join #CL_Stat_temp1 ofut (nolock) 
		on (ofut.SourceSystem = t.SourceSystem collate SQL_Latin1_General_CP1_CI_AS)

---
update #temp_CL_Stat_SS_ED set Comment = 'Known Issue: Claimant information not available in EDW for Openbox' where SourceSystem = 'OPENBOX' and EntityType = 'CLAIMANT'


-----Update possible error alert/warning scenarios
update #temp_CL_Stat_SS_ED set Comment = '***WARNING - POSSIBLE ERROR*** DATA MISSING IN EDW'
where isnull(Report_Category,'') = 'C - Daily Rows Processed Count' and Row_Count_1 = 0 and Row_Count_2 = 0
and (not (SourceSystem = 'OPENBOX' and EntityType = 'Claimant')) 	---exclude known scenarios


insert into #temp_CL_Stat_SS_ED (Report_Category) values ('D - ********************************************************')	---separator

---------------------Category #2 = E - Possible New Source Systems in EDW.MAP_POLICY_DIRECT OR MAP_CLM_EDW 

--------Excludes TIRS, RULEBOOK, VIPR that have their own tables outside of EDW
----ASSURED
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, Row_Count_1, Row_Count_2)
select distinct policy_source, count(distinct ASSRD_CD), count(distinct PLCY_NBR)
from map_policy_direct (nolock)
where 
	(policy_source 
		not in (select distinct SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS from #temp_CL_Stat_Base_SS_ED (nolock)))
	and policy_source not in ('FIRSTGEN', 'STEADFAST', 'VAULT') ---Known Exclusions 
group by policy_source

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, EntityType, Row_Count_1, Row_Count_2, Comment) 
select 'E - Missed Rows Count', SourceSystem, 'ASSURED', Row_Count_1, Row_Count_2, '***WARNING - POSSIBLE ERROR*** NEW EDW SOURCE SYSTEM DATA NOT BEING PROCESSED FOR COMPLIANCE LINK' 
from #CL_Stat_temp1

----BROKER 
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, Row_Count_1, Row_Count_2)
select distinct policy_source, count(distinct BRKR_CD), count(distinct PLCY_NBR)
from map_policy_direct (nolock)
where 
	(policy_source 
		not in (select distinct SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS from #temp_CL_Stat_Base_SS_ED (nolock)))
	and policy_source not in ('FIRSTGEN', 'STEADFAST', 'VAULT') ---Known Exclusions - TODO: UN-Comment in final version 
group by policy_source

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, EntityType, Row_Count_1, Row_Count_2, Comment) 
select 'E - Missed Rows Count', SourceSystem, 'BROKER', Row_Count_1, Row_Count_2, '***WARNING - POSSIBLE ERROR*** NEW EDW SOURCE SYSTEM DATA NOT BEING PROCESSED FOR COMPLIANCE LINK' 
from #CL_Stat_temp1

----CLAIMANT
IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, Row_Count_1, Row_Count_2)
select distinct m.claim_source, count(distinct m.CLMT_CODE), count(distinct m.CLM_MSTR_REF)
from 
	map_clm_edw (nolock) m 
	left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM (nolock) R1 on M.BE_ID=R1.CLM_SECT_OID and r1.CLM_PD_ORIG >0
where 
	ISNULL(m.clm_stat_name, 'Closed') NOT IN ('Finalised','Closed')
	and m.CLMT_CODE NOT IN ('-9999', 'NOOID','Not classified at this level')
	and (claim_source 
			not in (select distinct SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS from #temp_CL_Stat_Base_SS_ED (nolock)))
		and claim_source not in ('FIRSTGEN', 'STEADFAST', 'VAULT') ---Known Exclusions - TODO: UN-Comment in final version 
group by claim_source

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, EntityType, Row_Count_1, Row_Count_2, Comment) 
select 'E - Missed Rows Count', SourceSystem, 'CLAIMANT', Row_Count_1, Row_Count_2, '***WARNING - POSSIBLE ERROR*** NEW EDW SOURCE SYSTEM DATA NOT BEING PROCESSED FOR COMPLIANCE LINK' 
from #CL_Stat_temp1

----PAYEE
If OBJECT_ID('tempdb..#cl_stat_mce1') Is Not Null Drop Table #cl_stat_mce1 
Select m.CLM_MSTR_REF, m.claim_source, r1.PAYEE_OID 
into #cl_stat_mce1 
from map_clm_edw (nolock) m 
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM (nolock) R1 on M.BE_ID=R1.CLM_SECT_OID and r1.CLM_PD_ORIG >0
where ISNULL(clm_stat_name, 'Closed') NOT IN ('Finalised','Closed')
and CLMT_CODE NOT IN ('-9999', 'NOOID','Not classified at this level')

IF OBJECT_ID('tempdb..[#CL_Stat_temp1]') IS NOT NULL DELETE FROM #CL_Stat_temp1
INSERT INTO #CL_Stat_temp1 (SourceSystem, Row_Count_1, Row_Count_2)
select distinct mce.claim_source, count(distinct mpe.PAYEE_CD), count(distinct mce.CLM_MSTR_REF)
FROM 
	[EDW_PREPROD].[dbo].MAP_PAYEE_EDW (nolock) mpe
	inner join #cl_stat_mce1 (nolock) mce on mpe.BE_ID = mce.PAYEE_OID
where mpe.[END_DATE] = '9999-12-31' and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
		and (mce.claim_source 
				not in (select distinct SourceSystem COLLATE SQL_Latin1_General_CP1_CI_AS from #temp_CL_Stat_Base_SS_ED (nolock)))
			and claim_source not in ('FIRSTGEN', 'STEADFAST', 'VAULT') ---Known Exclusions - TODO: UN-Comment in final version 
group by mce.claim_source

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, EntityType, Row_Count_1, Row_Count_2, Comment) 
select 'E - Missed Rows Count', SourceSystem, 'PAYEE', Row_Count_1, Row_Count_2, '***WARNING - POSSIBLE ERROR*** NEW EDW SOURCE SYSTEM DATA NOT BEING PROCESSED FOR COMPLIANCE LINK' 
from #CL_Stat_temp1

insert into #temp_CL_Stat_SS_ED (Report_Category) values ('F - ********************************************************')	---separator

---------------------Category #3 = G - Daily Active Feed Row count by Source System

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, IsActive, IsCurrent, FeedName, Row_Count_1) 
select 'G - Daily Active Feed Row count by Source System', upper([System]), 
case 
	when IsActive = 1 then 'Yes'
	when IsActive = 0 then 'No'
end as isActive,
case 
	when IsCurrent = 1 then 'Yes'
	when IsCurrent = 0 then 'No'
end as IsCurrent,
upper(FeedName), COUNT(distinct CompanyCode) 
FROM   OFAC_ENTITY_MASTER
WHERE  (IsActive = 1) AND (IsCurrent = 1)
GROUP BY [System], IsActive, IsCurrent, feedname

insert into #temp_CL_Stat_SS_ED (Report_Category) values ('H - ********************************************************')	---separator

---------------------Category #4 = I - Daily DeActivate Feed Row count by Source System

insert into #temp_CL_Stat_SS_ED (Report_Category, SourceSystem, IsActive, IsCurrent, FeedName, Row_Count_1) 
select 'I - Daily DeActivate Feed Row count by Source System', upper([System]), 
case 
	when IsActive = 1 then 'Yes'
	when IsActive = 0 then 'No'
end as isActive,
case 
	when IsCurrent = 1 then 'Yes'
	when IsCurrent = 0 then 'No'
end as IsCurrent,
upper(FeedName), COUNT(distinct CompanyCode) 
FROM   OFAC_ENTITY_MASTER
WHERE  (IsActive = 0) AND (IsCurrent = 1)
GROUP BY [System], IsActive, IsCurrent, feedname;

insert into #temp_CL_Stat_SS_ED (Report_Category) values ('J - ********************************************************')	---separator
insert into #temp_CL_Stat_SS_ED (Report_Category) values ('J - ********************************************************')	---separator
insert into #temp_CL_Stat_SS_ED (Report_Category) values ('J - ********************************************************')	---separator



---#temp_CL_Stat_SS_ED has only daily dataset
update #temp_CL_Stat_SS_ED set [StatReportRunId] = @CurrReportRunId;
update #temp_CL_Stat_SS_ED set [StatReportRunDate] = Convert(date,GETUTCDATE(),120);


-----------------------------Final Output Query to put in CSV and/or Email
Insert into dbo.OFAC_STATS_Warnings (
	Report_Category	,
	SourceSystem,	
	EntityType	,	
	IsActive	,	
	IsCurrent	,	
	FeedName	,	
	Row_Count_1	,	
	Row_Count_2	,	
	Comment	,
	[StatReportRunId],
	[StatReportRunDate])
select  
	isnull(Report_Category, '') as Report_Category,
	isnull(SourceSystem, '') as SourceSystem,
	isnull(EntityType, '') as EntityType,
	isnull(IsActive, '') as IsActive,
	isnull(IsCurrent, '') as IsCurrent,
	isnull(FeedName, '') as FeedName,
	Row_Count_1 as Row_Count_Distinct_EntityType,
	Row_Count_2 as Row_Count_Distinct_Policy_Or_Claim,
	isnull(Comment, '') as Comment,
	isnull([StatReportRunId],'') as [StatReportRunId],
	isnull([StatReportRunDate],'') as [StatReportRunDate]

from #temp_CL_Stat_SS_ED (nolock) 
order by 1;


---------------------------------------------------------------------------

    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime = (
            SELECT sql_date
            FROM ETL.dbo.day
            WHERE today = 1
            );

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error,
        @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;
END TRY

BEGIN CATCH
    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error,
        @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name,
        @user_message = @vs_user_message,
        @status = 0,
        @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/
    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR (
            @vs_user_message,
            @vn_error_severity,
            @vn_error_state
            );
END CATCH;

