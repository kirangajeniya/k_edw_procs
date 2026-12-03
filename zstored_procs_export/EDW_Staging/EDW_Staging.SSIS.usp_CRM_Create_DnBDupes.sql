-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_CRM_Create_DnBDupes


CREATE PROCEDURE SSIS.usp_CRM_Create_DnBDupes
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_CRM_Create_DnBDupes

			10/30/2009  rmotiani		Conversion SP for D:\SCRIPTS\ 99_XX_DnBDupes.sql
			12/28/12	rmm				proc template



	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		

if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe0]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe0

if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe1]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe1

if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe3]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe3


if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe4]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe4


if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe5]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe5


if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe6]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe6

if exists (select * from edw_staging.dbo.sysobjects where id = object_id(N'[dbo].[_kent_dupe7]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table edw_staging.dbo._kent_dupe7







select distinct assrd_cd, plcy_nbr --, exp__1,incept__1,* 
into edw_staging.dbo._kent_dupe0
from edw_preprod.dbo.map_policy_direct
where 
exp__1 >= getdate()
and assrd_cd <> '-9999'
order by 1


select 
count(assrd_cd) as counter,
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
upper(assrd_legal_nm),' (PTY)',''),' PTY',''),' CORP.',''),'THE',''),'AND',''),', INC.',''),', INC',''),', LLP',''),' LLP',''),'INC.',''),' INC',''),' &',''),' CO.',''),' CO',''),', LTD.',''),' LTD.',''),' LTD' ,''),', LLC.',''),', LLC',''),' LLC',''),' LL','') as companylegalname,
assrd_ctry,
assrd_st,
assrd_addr_3,
assrd_d_and_b
into edw_staging.dbo._kent_dupe1
from edw_preprod.dbo.att_assrd
where end_date = '12/31/9999'
and assrd_d_and_b <> 'Uncoded'
and assrd_cd in (select assrd_cd from edw_staging.dbo._kent_dupe0)
group by 
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
upper(assrd_legal_nm),' (PTY)',''),' PTY',''),' CORP.',''),'THE',''),'AND',''),', INC.',''),', INC',''),', LLP',''),' LLP',''),'INC.',''),' INC',''),' &',''),' CO.',''),' CO',''),', LTD.',''),' LTD.',''),' LTD' ,''),', LLC.',''),', LLC',''),' LLC',''),' LL','') ,
assrd_ctry,assrd_st,assrd_addr_3,assrd_d_and_b
having count(assrd_cd) >1


select 
a.assrd_d_and_b,
a.assrd_cd,
a.assrd_legal_nm,
a.assrd_ctry,
a.assrd_st,
a.assrd_addr_1,
a.assrd_addr_2,
a.assrd_addr_3,
a.assrd_addr_4,
a.assrd_addr_5
into edw_staging.dbo._kent_dupe3
 from edw_staging.dbo._kent_dupe1 d
inner join edw_preprod.dbo.att_assrd a
on 
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
replace(replace(replace(
upper(a.assrd_legal_nm),' (PTY)',''),' PTY',''),' CORP.',''),'THE',''),'AND',''),', INC.',''),', INC',''),', LLP',''),' LLP',''),'INC.',''),' INC',''),' &',''),' CO.',''),' CO',''),', LTD.',''),' LTD.',''),' LTD' ,''),', LLC.',''),', LLC',''),' LLC',''),' LL','') = d.companylegalname
and a.assrd_d_and_b = d.assrd_d_and_b
and a.assrd_ctry = d.assrd_ctry
and a.assrd_st = d.assrd_st
and a.end_date = '12/31/9999'
and assrd_cd in (select assrd_cd from edw_staging.dbo._kent_dupe0)
order by 1,2


select 
'*' + convert(varchar(10),assrd_d_and_b) as db,
count(assrd_cd) as totmatches,
sum(case when left(assrd_cd,3) = 'DRA' then 1 else 0 end) as DRAMatches-- count(left(assrd_cd,3))
into edw_staging.dbo._kent_dupe4
from edw_staging.dbo._kent_dupe3 
group by convert(varchar(10),assrd_d_and_b) 
having count(assrd_cd) = 2 and sum(case when left(assrd_cd,3) = 'DRA' then 1 else 0 end) =1


select '*' + convert(varchar(10),assrd_d_and_b) as db,d3.* 
, case when assrd_cd like 'DRA%' then 1 else 0 end as sorter
into edw_staging.dbo._kent_dupe5
from edw_staging.dbo._kent_dupe3 d3
inner join edw_staging.dbo._kent_dupe4 d4
on '*' + convert(varchar(10),d3.assrd_d_and_b) = d4.db
order by 1,3





select d51.assrd_cd as Assured_Code
, d52.assrd_cd as MapsTo
,d52.assrd_legal_nm as [Name]
into edw_staging.dbo._kent_dupe6
from edw_staging.dbo._kent_dupe5 d51
inner join edw_staging.dbo._kent_dupe5 d52
on d51.db = d52.db and d52.assrd_cd not like 'DRA%'
where d51.assrd_cd like 'DRA%'



insert into edw_staging.dbo.MAP_CRM_ASSURED_DUPES 
select d6.* from edw_staging.dbo._kent_dupe6 d6
left outer join edw_staging.dbo.MAP_CRM_ASSURED_DUPES d
on d6.assured_code = d.assured_code
and d6.mapsto = d.mapsto
where d.Assured_Code is null





select d51.*
into edw_staging.dbo._kent_dupe7
from edw_staging.dbo._kent_dupe5 d51
inner join edw_staging.dbo._kent_dupe5 d52
on d51.db = d52.db and d52.assrd_cd not like 'DRA%'
left outer join edw_staging.dbo.MAP_CRM_ASSURED_DUPES d
on d51.assrd_cd = d.assured_code
and d52.assrd_cd = d.mapsto
where d51.assrd_cd is null
and d51.assrd_cd like 'DRA%'
order by d52.db,d52.sorter



						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

