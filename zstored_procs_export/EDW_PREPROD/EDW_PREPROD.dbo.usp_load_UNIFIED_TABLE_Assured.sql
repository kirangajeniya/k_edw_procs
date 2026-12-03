-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_UNIFIED_TABLE_Assured


CREATE PROCEDURE [dbo].[usp_load_UNIFIED_TABLE_Assured]
AS

/*****************************************************************************
**  Name:	dbo.[[usp_load_UNIFIED_TABLE_Assured]]
**  Desc:	This proc loads data into EDW_PREPROD.dbo.unified_table_detail_temp. 
**  It is where all the Assured source data is stored before mooving to unified_table_temp.

**  -----------------   ---------------------------------------
**   Author              Description
**	-----------------   ---------------------------------------
**	Mayur Rathi			Initial Version.
						Indiviual queries are created to insert data into unified detail temp table.
						The queries are seperated based on the Source System for Assured Service.

**  Mayur Rathi         CLR-71 (01-09-2024) VIPR Company Code trim to 120 characters  

**  Mayur Rathi         CLR-68 (23-09-2024) Removing address line 2,3,4,5 as they are getting data from same column for VIPR source systems
**  Mayur Rathi         CLR-73 (23-09-2024) Issue with Openbox Lloyds data due to branchcode value

**  Mayur Rathi         CLR-122 (28-10-2024) Adding Claim Status Business rule for assured and Broker Procedure
**  Parag Tambe			CLR-186 (10-Oct-2025) Backed-Out added to Rulebook Policy Status exclude list as per business advice
									
*****************************************************************************/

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
	@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;



---------------------Genius,Websure,Openbox,Dragon------------------


    Insert Into dbo.OFAC_Unified_Detail_Temp (
        SourceSystem,
        --Entity_Type,
        EntityDescription,
        [Name],
        Code ,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        City,
        [State] ,
        Country, 
        PostalCode,
        DOB,
        PolicyStatus,
        PolicyStartDate,
        PolicyEndDate,
        UnderwriterName, 
        PolicyNumber ,
        Icno,
        Branch,
        LOB,
        Department,
		PremiumAmount)
            Select Distinct 
                CONVERT(NVARCHAR(256),TRIM(mpd.policy_source)) as SourceSystem,
                --'' as Entity_Type,
                'Assured' as EntityDescription,
                CONVERT(NVARCHAR(800),TRIM(assrd.ASSRD_LEGAL_NM)) as [Name], 
                CONVERT(NVARCHAR(1000),TRIM(assrd.assrd_cd)) as Code ,
                CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address1,
                CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address2,
                CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address3,
                CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address4,
                CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address5,
                '' as City,
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_ST], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_CTRY], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Country,
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_POSTAL_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS Postalcode,
                NULL AS DOB,
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyStatus,
                mpd.INCEPT__1 as PolicyStartDate,
                mpd.EXP__1 as PolicyEndDate ,
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Underwritername ,
                CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Policynumber,
                '' as ICNO,
                CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Branch, 
                CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as LOB, 
                CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Department,
				rdw.PREMIUMUSD as PremiumAmount
                from dbo.ATT_ASSRD_EDW (nolock) assrd 
                inner join #MPD mpd on assrd.BE_ID=mpd.assrd 
				Left Join #rs_direct_underwriting_temp rdw on 
					mpd."BE_ID" = rdw."DIRECT_MSTR_PLCY_OID"
                where mpd.[policy_source] in ('Genius','Websure','Openbox','Dragon')  
				and assrd.[ASSRD_CD] NOT IN ('-9999', 'NOOID','Not classified at this level');
               


--        ------------------------Openbox----------------------------

--    Insert Into dbo.OFAC_Unified_Detail_Temp (
--        SourceSystem,
--        --Entity_Type,
--        EntityDescription,
--        [Name],
--        Code ,
--        Address1,
--        Address2,
--        Address3,
--        Address4,
--        Address5,
--        City,
--        [State] ,
--        Country, 
--        PostalCode,
--        DOB,
--        PolicyStatus,
--        PolicyStartDate,
--        PolicyEndDate,
--        UnderwriterName, 
--        PolicyNumber ,
--        Icno,
--        Branch,
--        LOB,
--        Department,
--		PremiumAmount)
--        Select distinct 
--                TRIM(policy_source) as SourceSystem,
--                --'' as Entity_Type,
--                'Assured' as EntityDescription,
--                TRIM(mpd.ASSRD_LEGAL_NM) as Name,
--                TRIM(mpd.assrd_cd) as Code,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ADDR_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address4,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ADDR_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address5,
--                '' as City,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as State,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ASSRD_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as PostalCode,
--                NULL AS DOB,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus ,
--                INCEPT__1 as Policy_Startdate,
--                EXP__1 as PolicyEnddate,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName, 
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber, 
--                '' as ICNO,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(isnull(mpd.branch_name,c.SunBranchCode), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,  --CLR-73
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as LOB,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Department,
--				(rdw.PREMIUMUSD) as PremiumAmount
--                from #MPD mpd left join dbo.MAP_CONTRACT_EDW c on c.CEDNG_COMPANY_CD=mpd.ASSRD_CD 
--				Left Join #rs_direct_underwriting_temp rdw on 
--					mpd.BE_ID = rdw.DIRECT_MSTR_PLCY_OID
--				where POLICY_SOURCE = 'OPENBOX' and mpd.[ASSRD_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
--                ;

---------------------------------Websure-----------------------------

--    Insert Into dbo.OFAC_Unified_Detail_Temp (
--        SourceSystem,
--        --Entity_Type,
--        EntityDescription,
--        [Name],
--        Code ,
--        Address1,
--        Address2,
--        Address3,
--        Address4,
--        Address5,
--        City,
--        [State] ,
--        Country, 
--        PostalCode,
--        DOB,
--        PolicyStatus,
--        PolicyStartDate,
--        PolicyEndDate,
--        UnderwriterName, 
--        PolicyNumber ,
--        Icno,
--        Branch,
--        LOB,
--        Department)
--        Select Distinct 
--                TRIM(policy_source) as SourceSystem,
--                --'' as Entity_Type,
--                'Assured'  as EntityDescription,
--                TRIM(mpd.ASSRD_LEGAL_NM) as [Name],
--                TRIM(mpd.assrd_cd) as Code ,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
--                '' as City,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_ST], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_CTRY], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_POSTAL_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as PostalCode,
--                NULL AS DOB,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
--                INCEPT__1 as PolicyStartDate,
--                EXP__1 as PolicyEndDate,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName, 
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber, 
--                '' as ICNO,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as LOB,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Department
--                from dbo.ATT_ASSRD_EDW assrd left join #MPD mpd on assrd.BE_ID=mpd.assrd 				
--				where mpd.[policy_source] = 'WEBSURE' and mpd.[ASSRD_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
--                ;



---------------------------Dragon-------------------------

--    Insert Into dbo.OFAC_Unified_Detail_Temp (
--        SourceSystem,
--        --Entity_Type,
--        EntityDescription,
--        [Name],
--        Code ,
--        Address1,
--        Address2,
--        Address3,
--        Address4,
--        Address5,
--        City,
--        [State] ,
--        Country, 
--        PostalCode,
--        DOB,
--        PolicyStatus,
--        PolicyStartDate,
--        PolicyEndDate,
--        UnderwriterName, 
--        PolicyNumber ,
--        Icno,
--        Branch,
--        LOB,
--        Department)
--        Select Distinct 
--                TRIM(policy_source) as SourceSystem,
--                --'' as Entity_Type,
--                'Assured'  as EntityDescription,
--                TRIM(REPLACE(mpd.ASSRD_LEGAL_NM, CHAR(9), ' ')) as [Name],
--                TRIM(REPLACE(mpd.assrd_cd, CHAR(9), ' ')) as Code,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.ASSRD_ADDR_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
--                '' as City,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_ST], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_CTRY], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(assrd.[ASSRD_POSTAL_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as PostalCode,
--                NULL AS DOB,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
--                INCEPT__1 as PolicyStartDate ,
--                EXP__1 as PolicyEndDate ,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName ,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber, 
--                '' as ICNO,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as LOB,  
--                TRIM(REPLACE(REPLACE(REPLACE(REPLACE(PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Department
--                from dbo.ATT_ASSRD_EDW assrd left join #MPD mpd on assrd.BE_ID=mpd.assrd 
--				where mpd.[policy_source] = 'DRAGON'   and mpd.[ASSRD_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')             
--                ;


----------------------------------------TIRS---------------------------------------------------

    Insert Into dbo.OFAC_Unified_Detail_Temp (
        SourceSystem,
        --Entity_Type,
        EntityDescription,
        [Name],
        Code ,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        City,
        [State] ,
        Country, 
        PostalCode,
        DOB,
        PolicyStatus,
        PolicyStartDate,
        PolicyEndDate,
        UnderwriterName, 
        PolicyNumber ,
        Icno,
        Branch,
        LOB,
        Department)
         select distinct		
            CONVERT(NVARCHAR(256),TRIM(c.PLCY_SRC)) as SourceSystem,			
            'Assured' as EntityDescription,		
            CONVERT(NVARCHAR(800),TRIM(c.CEDNG_COMPANY_NAME)) AS [Name],		
            CONVERT(NVARCHAR(1000),TRIM(c.CEDNG_COMPANY_CD)) as Code,		
            CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDNG_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address1,		
            CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDNG_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address2,		
            CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDNG_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address3,		
            '' as Address4, -- Not applicable as per future mapping
            '' as Address5, -- Not applicable as per future mapping	
            CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.[CEDNG_CITY], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as City,
            CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDING_STATE, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],		
            CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDING_COUNTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Country,		
            CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CEDNG_ZIP, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as PostalCode,
            NULL AS DOB, -- Not applicable as per future mapping
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CNTRCT_STATUS_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyStatus, 
            c.INCEPT_DT as PolicyStartDate,
            c.EXP_DT as PolicyEndDate,
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CUR_UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as UnderwriterName,
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CONTRACT_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyNumber, 
            '' as ICNO, -- Not applicable as per future mapping
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.SunBranchCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Branch,
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.DIV_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as LOB,
            CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Department
            from dbo.MAP_CONTRACT_EDW (nolock) c
            LEFT JOIN [WHSUSR].[RS_RI_CLAIMS] (nolock) ric ON c.[BE_ID] = ric.[CNTRCT_SEC_OID]
            LEFT JOIN [dbo].[MAP_TIRS_CLM] (nolock) t ON ric.[CLM_TXN_OID] = t.[BE_ID] 
            where
            c.END_DATE = '9999-12-31'
            and c.CEDNG_COMPANY_CD NOT IN ('-9999', 'NOOID', 'Not classified at this level')	
            and ((isnull(c.CNTRCT_STATUS_CD, '') in ('A','T','U')	
		    and c.EXP_DT >= GETDATE()) or isnull(t.TIRS_CLM_STATUS_CD, '') = 'O')
            and t.END_DATE = '9999-12-31';
-----------------------------------------VIPR----------------------------------------------------
------Get distinct policy numbers from vipr table
If(OBJECT_ID('tempdb..#temp_ofac_vipr_plcy') Is Not Null) 
	drop table #temp_ofac_vipr_plcy


select distinct internal_reference
into #temp_ofac_vipr_plcy
from dbo.VIPR_Bordereaux_Premium_Combined (nolock)
where Risk_Expiry_Date >= GETDATE() ;

create index #temp_ofac_vipr_1_idx1 on #temp_ofac_vipr_plcy (internal_reference);

------Gather required details from matching mpd policies (w/o status filter) 
If(OBJECT_ID('tempdb..#temp_ofac_vipr_mpd_plcy') Is Not Null) Drop Table #temp_ofac_vipr_mpd_plcy
CREATE TABLE #temp_ofac_vipr_mpd_plcy (
	PLCY_NBR varchar(200),		
	PLCY_STAT_NAME varchar(200),
	UW_NAME varchar(200),
	BRANCH_NAME varchar(200),
	PLCY_LOB_NAME varchar(200),
	PLCY_PROD_DEPT_NAME varchar(200)
) ;

insert into #temp_ofac_vipr_mpd_plcy
(
	PLCY_NBR,
	PLCY_STAT_NAME,
	UW_NAME,
	BRANCH_NAME,
	PLCY_LOB_NAME,
	PLCY_PROD_DEPT_NAME
)
select distinct
	mpd.plcy_nbr,
	mpd.PLCY_STAT_NAME,
	mpd.UW_NAME,
	mpd.BRANCH_NAME,
	mpd.PLCY_LOB_NAME,
	mpd.PLCY_PROD_DEPT_NAME
from 
	dbo.map_policy_direct mpd (nolock) 
	inner join #temp_ofac_vipr_plcy vplcy (nolock) on mpd.plcy_nbr = vplcy.internal_reference 	;

create index #temp_ofac_vipr_mpd_plcy_idx1 on #temp_ofac_vipr_mpd_plcy (PLCY_STAT_NAME,PLCY_NBR);

------delete expired policies w/o open claims - 165 rows - 5 secs
delete from #temp_ofac_vipr_mpd_plcy
where 
plcy_stat_name in ('Cancelled','Expired','Lapsed')
and plcy_nbr not in
(
	select 
		distinct internal_reference collate Latin1_General_CI_AI
	from 
		dbo.VIPR_Bordereaux_LloydsClaim (nolock)
	where
		isnull(Full_Name_Or_Company_Name,'') not in ('---','','0')
		and isnull(Claimant_Name,'') not in ('---','','0')
		and isnumeric(Claimant_Name) = 0
		and COALESCE(Claim_Status, 'Closed') NOT IN ('Finalised','Canceled','Inactive', 'Closed', 'C', 'File Closed', 'Declined', 'Withdrawn', 'Duplicate', 'CLOSE', 'Resolved', 'Re-closed', 'Closed this month')

)
;

--------------Step-2 - Get required details from VIPR table into temp table 2 - #temp_ofac_vipr_1

If(OBJECT_ID('tempdb..#temp_ofac_vipr_1') Is Not Null) Drop Table #temp_ofac_vipr_1
CREATE TABLE #temp_ofac_vipr_1 (
	[Name]		varchar(1000),	
	Internal_Reference varchar(800),
	Binder_UMR varchar(800),
	Insured_Address	varchar(4000),
	Insured_State_or_Province varchar(800),
	Insured_Postcode_or_Zip_Code varchar(800),
	Insured_Country	varchar(800),		
	Risk_Expiry_Date datetime,
	Risk_Inception_Date	datetime,
	Year_of_Account	varchar(50)
) ;
CREATE INDEX #temp_ofac_vipr_1_idx1 ON #temp_ofac_vipr_1 (Internal_Reference);

CREATE INDEX #temp_ofac_vipr_1_idx2 ON #temp_ofac_vipr_1 (Binder_UMR);

----for insured (with country name)
insert into #temp_ofac_vipr_1 
(
	[Name],
	Internal_Reference,
	Binder_UMR,
	Insured_Address,
	Insured_State_or_Province,
	Insured_Postcode_or_Zip_Code,
	Insured_Country,			
	Risk_Inception_Date,
	Risk_Expiry_Date,
	Year_of_Account
)
Select  distinct			
	VIPR.Insured_Full_Name_or_Company_Name,
	VIPR.Internal_Reference,	
	VIPR.Binder_UMR,			
	VIPR.Insured_Address, 
	VIPR.Insured_State_or_Province, 
	VIPR.Insured_Postcode_or_Zip_Code, 	
	mdm_ctry.[Name] as Insured_Country,
	VIPR.Risk_Inception_Date,
	VIPR.Risk_Expiry_Date,
	VIPR.Year_Of_Account
from 
	dbo.VIPR_Bordereaux_Premium_Combined VIPR (nolock)
		left join MDS.mdm.Country mdm_ctry (nolock) on mdm_ctry.[ISO Alpha-2 Code] collate Latin1_General_CI_AI = VIPR.Insured_Country
where
	isnull(VIPR.Insured_Full_Name_or_Company_Name,'') not in ('---','','0')
	AND ISNUMERIC(VIPR.Insured_Full_Name_or_Company_Name) = 0   
	AND VIPR.Risk_Expiry_Date >= GETDATE() ;

----for coverholder
insert into #temp_ofac_vipr_1 
(
	[Name],
	Internal_Reference,
	Binder_UMR,
	Risk_Inception_Date,
	Risk_Expiry_Date,
	Year_of_Account
)
Select  distinct			
	VIPR.Coverholder_Name, 
	VIPR.Internal_Reference,	
	VIPR.Binder_UMR,			
	VIPR.Risk_Inception_Date,
	VIPR.Risk_Expiry_Date,
	VIPR.Year_Of_Account
from 
	dbo.VIPR_Bordereaux_Premium_Combined VIPR (nolock)
where
	isnull(VIPR.Coverholder_Name,'') not in ('---','','0')
	AND ISNUMERIC(VIPR.Coverholder_Name) = 0   
	AND VIPR.Risk_Expiry_Date >= GETDATE() ;

--------------Step-3 - insert into the final unified temp table (only do code conversions here once) - **** PLEASE Re-add all the trim/replace etc. - 514,061 - 21 secs
   
Insert Into dbo.OFAC_Unified_Detail_Temp (
    SourceSystem,
    --Entity_Type,
    EntityDescription,
    [Name],
    Code ,
    Address1,
    Address2,
    Address3,
    Address4,
    Address5,
    City,
    [State] ,
    Country, 
    PostalCode,
    DOB,
    PolicyStatus,
    PolicyStartDate,
    PolicyEndDate,
    UnderwriterName, 
    PolicyNumber ,
    Icno,
    Branch,
    LOB,
    Department,
	YearOfAccount)
select distinct 
	'VIPR' as SourceSystem,
    'Assured' as EntityDescription,
    VIPR.[Name],			---will include both insured and coverholder
	CONVERT(NVARCHAR(1000),CAST('VIPR_' + REPLACE(LTRIM(RTRIM(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
		REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(Replace(Replace(Replace(VIPR.[Name],'Ã¯Â¿Â½','A'),
		'Ã¯Â¿Â½','e'),'Ã¯Â¿Â½','o'),'Ã¯Â¿Â½', 'AE'), ':', ''), '@', ''), '+', ''), '#', ''), '%', ''),--
		'\', ''), '!', ''), '=', ''), 'Ã¯Â¿Â½', ''), 'Ã¯Â¿Â½', ''), 'Ã¢â‚¬Â', ''), '*', ''), '{', ''), '}', ''),--
		']', ''), '[', ''), 'Ã¯Â¿Â½', ''), 'Ã¯Â¿Â½'  COLLATE Latin1_general_CI_AS, 'D'), 'Ã¯Â¿Â½', 'oe'), 'Ã¯Â¿Â½', ''), 'Ã¯Â¿Â½', ''), 'Ã¯Â¿Â½', ''), '<', ''),
		'>', ''), ';', ' '), '''', ' '), CHAR(145), ' '), CHAR(146), ' '), '?', ' '), '`', ' '), '"', ' '), '-', ' '),
		'&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''),
		CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')
		)), ' ', '_') COLLATE SQL_Latin1_General_CP1253_CI_AI as varchar(120))) as Code,  --CLR-71

    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.Insured_Address, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address1,		--Address1
    '' as Address2,							--as vipr.Address2,
    '' as Address3,							--as vipr.Address3,
    '' as Address4,							--as vipr.Address4,
    '' as Address5,							--as vipr.Address5,
    NULL as City,						--AS City,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.Insured_State_or_Province, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))  as state,	
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.Insured_Country, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Country,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.Insured_Postcode_or_Zip_Code, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Postalcode,
    NULL as DOB,						--AS DOB,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Policystatus,		--as PolicyStatus,				
    vipr.Risk_Inception_Date as Policystartdate,
    vipr.Risk_Expiry_Date as Policyenddate,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Underwritername,				--as Underwritername ,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.Internal_Reference, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Policynumber,	---no binder_umr
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vipr.binder_umr, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))  as Icno,			--as ICNO,			---keep binder_umr here if cognos has it
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as branch,			--as BRANCH ,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as LOB,			--as LOB,
   CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE( vmpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Department,	--as Department,
	vipr.Year_of_Account as YearOfAccount
from #temp_ofac_vipr_1 vipr (nolock)
	left join #temp_ofac_vipr_mpd_plcy vmpd (nolock) on vipr.Internal_Reference = vmpd.PLCY_NBR;

---------------------------------------Rulebook----------------------------------------------
/*
    WITH pd_cte_current
        AS (SELECT *,
                ROW_NUMBER() OVER (PARTITION BY QuoteReference ORDER BY LastUpdatedDate DESC) AS PartitionRowNumber
            FROM AW_SRC.rulebook.PolicyDetail
        )
 */       
    Insert Into dbo.OFAC_Unified_Detail_Temp (
        SourceSystem,
        --Entity_Type,
        EntityDescription,
        [Name],
        Code ,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        City,
        [State] ,
        Country, 
        PostalCode,
        DOB,
        PolicyStatus,
        PolicyStartDate,
        PolicyEndDate,
        UnderwriterName, 
        PolicyNumber ,
        Icno,
        Branch,
        LOB,
        Department)
        /*
        SELECT distinct
            'RuleBook' as SOURCESYSTEM,
            --'' AS ENTITY_TYPE,
            'Assured' as ENTITYDESCRIPTION,
            TRIM((REPLACE(ins.[Name], ',', ''))) AS [NAME],
			'RB_'+ REPLACE(TRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ins.[Name], '-', ' '), '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''), CHAR(160), ''), CHAR(194), ''), CHAR(195), ''), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')), ' ', '_') AS CODE,           
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS ADDRESS1,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS ADDRESS2,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS ADDRESS3,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.City, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS ADDRESS4,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.Region, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS ADDRESS5,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.City, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as City,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.[State], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ') )AS [STATE],
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.CountryThreeDigitCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS COUNTRY,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.Postcode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS POSTALCODE,
            NULL AS DOB,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pd.status, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) AS POLICYSTATUS,
            pd.Inception AS POLICYSTARTDATE,
            pd.Expiry AS POLICYENDDATE,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.Underwriter, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) AS UNDERWRITERNAME,
            LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.RecordEntryID, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) AS POLICYNUMBER,
            '' AS ICNO,
            TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.Branch, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) AS BRANCH,
            '' AS LOB,
            '' AS DEPARTMENT
        from AW_SRC.rulebook.Insured ins
            left join AW_SRC.rulebook.Policy pol
                on ins.RecordEntryID = pol.RecordEntryId and ins.SchemeGUID = pol.SchemeGuid
            left join pd_cte_current as pd
                ON pd.RecordEntryId = ins.RecordEntryId
                AND pd.PartitionRowNumber = 1
        where pd.status NOT IN ( 'Cancelled', 'Declined', 'Deleted Renewal','NTU')
            and pd.Expiry > GETDATE()
            and ISNULL(pd.QuoteValidUntil, '2999-12-31') > GETDATE();

*/--Changed the code to below on 02/21/2025-Vasudeva--


SELECT distinct
	'RuleBook' as SOURCESYSTEM,
    'Assured' as ENTITYDESCRIPTION,
    CONVERT(NVARCHAR(800),TRIM((REPLACE(ins.[Name], ',', '')))) AS [NAME],
	'RB_'+ CONVERT(NVARCHAR(1000),REPLACE(TRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ins.[Name], '-', ' '), '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''), CHAR(160), ''), CHAR(194), ''), CHAR(195), ''), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')), ' ', '_')) AS CODE,           
    CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS ADDRESS1,
    CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS ADDRESS2,
    CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.AddressLine3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS ADDRESS3,
    CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.City, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS ADDRESS4,
    CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.Region, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS ADDRESS5,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.City, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as City,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.[State], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS [STATE],
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.CountryThreeDigitCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS COUNTRY,
    CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ins.Postcode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) AS POSTALCODE,
    NULL AS DOB,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pd.[status], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) AS POLICYSTATUS,
    pd.Inception AS POLICYSTARTDATE,
    pd.Expiry AS POLICYENDDATE,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.Underwriter, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) AS UNDERWRITERNAME,
    CONVERT(NVARCHAR(256),LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.RecordEntryID, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) AS POLICYNUMBER,
    '' AS ICNO,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pol.Branch, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) AS BRANCH,
    '' AS LOB,
    '' AS DEPARTMENT
from AW_SRC.rulebook.Insured ins (nolock)
    left join AW_SRC.rulebook.[Policy] pol (nolock) on ins.RecordEntryID = pol.RecordEntryId and ins.SchemeGUID = pol.SchemeGuid
    left join AW_SRC.rulebook.PolicyDetail pd (nolock) on pd.RecordEntryId = pol.RecordEntryId
where isnull(pd.[status],'') NOT IN ( 'Cancelled', 'Declined', 'Deleted Renewal','NTU', 'Booked', 'Bound', 'Backed-Out')	--Backed-Out added to exclude list as per business advice - CLR-186
	and (
		(isnull(pd.[Status],'') <> 'Quoted' and pd.Expiry > GETDATE()) or
		(isnull(pd.[Status],'') = 'Quoted' and pd.QuoteValidUntil > GETDATE())
	)	;

		
---------------------------------------- Premium-----------------------------------------------------------------------
----------------------All countries premium xmm600 ----------------------------------



WITH 
ph_cte1 AS
(
    SELECT 
        assrd.*,
        SUBSTRING(
            assrd.assrd_cd,
            4,
            CASE 
                WHEN CHARINDEX('_', assrd.assrd_cd) > 3 THEN CHARINDEX('_', assrd.assrd_cd) - 4
                ELSE 1000
            END
        ) AS assured_code_acno,
        mpd1.policy_source,
        mpd1.PLCY_STAT_NAME,
        mpd1.UW_NAME,
        mpd1.PLCY_NBR,
        mpd1.BRANCH_NAME,
        mpd1.PLCY_LOB_NAME,
        mpd1.PLCY_PROD_DEPT_NAME,
        mpd1.INCEPT__1,
        mpd1.EXP__1,
		rdw.PremiumUSD
    FROM EDW_PREPROD.DBO.att_assrd_edw (nolock) assrd
    LEFT JOIN #MPD mpd1
        ON assrd.be_id = mpd1.ASSRD
	Left Join #rs_direct_underwriting_temp rdw on 
		mpd1."BE_ID" = rdw."DIRECT_MSTR_PLCY_OID"
    WHERE mpd1.policy_Source = 'Premium'
)

Insert Into dbo.OFAC_Unified_Detail_Temp (
        SourceSystem,
        --Entity_Type,
        EntityDescription,
        [Name],
        Code,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
		City,
        [State] ,
        Country, 
        PostalCode,
        DOB,
        PolicyStatus,
        PolicyStartDate,
        PolicyEndDate,
        UnderwriterName, 
        PolicyNumber,
        Icno,
        Branch,
        LOB,
        Department,
		PremiumAmount)
-- Final select statement with optimized joins
SELECT DISTINCT
    CONVERT(NVARCHAR(256),TRIM(ph_cte1.policy_source)) AS SOURCESYSTEM,
    'Assured' AS ENTITYDESCRIPTION,
    CONVERT(NVARCHAR(256),TRIM(ph_cte1.ASSRD_LEGAL_NM)) AS [NAME],
    CONVERT(NVARCHAR(256),TRIM(ph_cte1.assrd_cd)) AS CODE,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS ADDRESS1,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS ADDRESS2,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS ADDRESS3,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ADDR_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS ADDRESS4,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ADDR_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS ADDRESS5,
    '' AS City,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS [STATE],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS COUNTRY,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.ASSRD_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' '))) AS POSTALCODE,
NULL AS DOB,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS POLICYSTATUS,
ph_cte1.INCEPT__1 AS POLICYSTARTDATE,
ph_cte1.EXP__1 AS POLICYENDDATE,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS UNDERWRITERNAME,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS POLICYNUMBER,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(xmm.acno, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS ICNO,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS BRANCH,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS LOB,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(ph_cte1.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ''))) AS DEPARTMENT,
ph_cte1.PremiumUSD as PremiumAmount
FROM ph_cte1
LEFT JOIN #All_Premium_xmm600_temp xmm
ON ph_cte1.assured_code_acno COLLATE DATABASE_DEFAULT = xmm.acno COLLATE DATABASE_DEFAULT
WHERE
ph_cte1.policy_source = 'Premium'
AND ph_cte1.ASSRD_CD NOT IN ('-9999', 'NOOID','Not classified at this level')
;

---------------------------------------- Premium Singapore -----------------------------------------------------------------------

--No longer required as all the Premium from all the regions is coming in above query

/* Premium Singapore is coming from above query
    with ps_cte1
        as (select *,
                SUBSTRING(Assured_Code,
                                4,
                                CASE
                                    WHEN CHARINDEX('_', Assured_Code) > 0 THEN
                                        CHARINDEX('_', Assured_Code) - 4
                                    ELSE
                                        1000
                                END
                            ) as assured_code_acno
            from EDW_PREPROD.DBO.LOOKUP_POLICY_ASSURED_ADDRESS
            WHERE Assured_Code LIKE (('PSG001280P')) + '%')
        )
        
    Insert Into dbo.OFAC_Unified_Detail_Temp (
        SourceSystem,
        --Entity_Type,
        EntityDescription,
        [Name],
        Code ,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        [State] ,
        Country, 
        PostalCode,
        DOB,
        PolicyStatus,
        PolicyStartDate,
        PolicyEndDate,
        UnderwriterName, 
        PolicyNumber ,
        Icno,
        Branch,
        LOB,
        Department)
        SELECT distinct
            mpd.policy_source as SOURCESYSTEM,
            --'' AS ENTITY_TYPE,
            'Assured' as ENTITYDESCRIPTION,
            lpaa.ASSURED_LEGAL_NAME AS [NAME],
            lpaa.ASSURED_CODE AS CODE,
            lpaa.ASSURED_ADDRESS_LINE_1 AS ADDRESS1,
            lpaa.ASSURED_ADDRESS_LINE_2 AS ADDRESS2,
            lpaa.ASSURED_ADDRESS_LINE_3 AS ADDRESS3,
            lpaa.ASSURED_ADDRESS_LINE_4 AS ADDRESS4,
            lpaa.ASSURED_ADDRESS_LINE_5 AS ADDRESS5,
            lpaa.ASSURED_STATE AS [STATE],
            lpaa.ASSURED_COUNTRY AS COUNTRY,
            lpaa.ASSURED_POSTAL_CODE AS POSTALCODE,
            NULL AS DOB,
            mpd.PLCY_STAT_NAME AS POLICYSTATUS,
            ape.INCEPT__1 AS POLICYSTARTDATE,
            ape.EXP__1 AS POLICYENDDATE,
            mpd.UW_NAME AS UNDERWRITERNAME,
            mpd.PLCY_NBR AS POLICYNUMBER,
            psxmm.acno AS ICNO,
            mpd.BRANCH_NAME AS BRANCH,
            mpd.PLCY_LOB_NAME AS LOB,
            mpd.PROD_NAME AS DEPARTMENT
        FROM EDW_PREPROD.DBO.LOOKUP_POLICY_ASSURED_ADDRESS lpaa
            LEFT JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT mpd
                ON lpaa.ASSURED_CODE = mpd.ASSRD_CD
            LEFT JOIN EDW_PREPROD.DBO.ATT_PLCY_EDW ape
                ON mpd.MSTR_PLCY_CD = ape.MSTR_PLCY_CD
            left join ps_cte1 psl1
                on lpaa.Assured_Code = psl1.Assured_Code
            LEFT JOIN AW_SRC.premium_hongkong.xmm600 psxmm
                ON psl1.assured_code_acno COLLATE DATABASE_DEFAULT = psxmm.acno COLLATE DATABASE_DEFAULT
        WHERE lpaa.Assured_Code LIKE (('PSG001280P')) + '%')
            AND mpd.END_DATE = '9999-12-31'
            AND mpd.[ASSRD_CD] not IN ('-9999', 'NOOID')
            AND mpd.[EXP__1] >= GETDATE();
*/   
--------------------------------------------------------------------------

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

