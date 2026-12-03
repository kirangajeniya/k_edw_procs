-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_GNS_BUILD_AGEDOUT


CREATE PROCEDURE dbo.usp_GNS_BUILD_AGEDOUT

AS 

	/*****************************************************************************
	**		Name:	dbo.usp_GNS_BUILD_AGEDOUT
	**		Desc:	Builds historic ceded Aged Out data in QA
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/12/2013	Tom Quinn		initial version
	**		
	**		
	**		
	**		
	**      
	**      
	******************************************************************************/


    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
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
    
    DECLARE @monthEndDate DATETIME ,
    @accountingPeriod VARCHAR(20),
    @geniusMonthEnd VARCHAR(20)
    
    SET @monthEndDate = '02/28/2014'
    SET @accountingPeriod = '11402'
    SET @geniusMonthEnd = '1140228'

    BEGIN TRY 

        BEGIN TRANSACTION 
		
/*
USE [SRC_GENIUS_DB]
GO
CREATE NONCLUSTERED INDEX NCI_ZSE5_AGEDOUT
ON [dbo].[ZSE5DF00_StatisticsPosting] ([E5SQTX])
INCLUDE ([E5MINB],[E5E6CD],[E5E0CD],[E5MPNB],[E5TRRF],[E5N1CD],[E5CNCD],[E5DJD1],[E5TAQR],[E5TAQS],[E5TAQV],[E5TARB],[E5TARG],[E5E5AB],[E5E5A9],[E5TARI],[E5SIDT],[E5S1NC])
GO
*/

IF EXISTS ( SELECT  *
            FROM    EDW_PREPROD.dbo.sysobjects
            WHERE   name = 'LOOKUP_GNS_AGEDOUT' ) 
    DROP TABLE EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT   



select --top 100 
convert(varchar(50),BLCNCD) collate Latin1_General_CI_AI IssuingCompanyCode
,convert(varchar(50),BLMABN) collate Latin1_General_CI_AI  BranchCode
,convert(varchar(50),usb.BranchName) collate Latin1_General_CI_AI  BranchName
,convert(varchar(50),BLOZCD) collate Latin1_General_CI_AI  MajorAccType
,convert(varchar(50),BQS5TX) collate Latin1_General_CI_AI  MajorAccTypeText
,convert(varchar(50),BLO0CD) collate Latin1_General_CI_AI  MinorAcctType
,convert(varchar(50),E5SQTX) collate Latin1_General_CI_AI  Period
,CASE 
WHEN E5RXST = '1' THEN 'Cash'
WHEN E5RXST = '2' THEN 'Journal'
WHEN E5RXST = '3' THEN 'Premium'
WHEN E5RXST = '4' THEN 'Claim'
ELSE '' END AS JournalType
,'20' + SUBSTRING(E5SQTX,1,2) + '/' + RIGHT(E5SQTX,2) collate Latin1_General_CI_AI AccountingPeriod
,convert(varchar(50),BLMHCD) collate Latin1_General_CI_AI  AccountCode
,convert(varchar(50),E5N1CD) collate Latin1_General_CI_AI  CompanyCode
,convert(varchar(50),isnull(Company.NANANM,'')) collate Latin1_General_CI_AI CompanyName
,convert(varchar(50),mpd.PLCY_PROD_DEPT_CD) collate Latin1_General_CI_AI  ProductDepartmentCode
,convert(varchar(50),mpd.PLCY_PROD_DEPT_NAME) collate Latin1_General_CI_AI  ProductDepartmentName
,convert(varchar(50),mpd.PLCY_LOB_CD) collate Latin1_General_CI_AI LOBCode
,convert(varchar(50),mpd.PLCY_LOB_NAME) collate Latin1_General_CI_AI LOBName
,convert(datetime,EDW_staging.dbo.udfOconv(MAICDT)) InceptionDate
,convert(datetime,EDW_staging.dbo.udfOconv(MAEKDT)) ExpiryDate
,convert(varchar(50),isnull(FAFAMR,'')) collate Latin1_General_CI_AI ClaimMasterRef
,convert(varchar(50),isnull(FAFATL,'')) collate Latin1_General_CI_AI ClaimName
,case 
when E5TARI = '1' then 'Fully Unallocated'
when E5TARI = '2' then 'Fully Allocated'
when E5TARI = '3' then 'Partially Allocated'
when E5TARI = '4' then 'Provisionally Allocated'
when E5TARI = '5' then 'Pre-allocated'
end  AllocationStatus

,convert(varchar(50),ORIG_CURR_CD) collate Latin1_General_CI_AI OriginalCurrencyCode
,convert(varchar(50),E5TAQR) collate Latin1_General_CI_AI OurRef
,convert(varchar(50),isnull(mpr.PLCY_TYPE_CD,'')) collate Latin1_General_CI_AI CededPolicyType
,convert(varchar(50),isnull(mpr.PLCY_TYPE_NAME,'')) collate Latin1_General_CI_AI CededPolicyTypeName
,convert(varchar(50),E5TAQV) collate Latin1_General_CI_AI AuditNo
,convert(varchar(50),E5TAQS) collate Latin1_General_CI_AI  OtherRef
,convert(varchar(50),ltrim(rtrim(maporf))) collate Latin1_General_CI_AI  PolicyNumber
,convert(varchar(50),E5TRRF) collate Latin1_General_CI_AI  TransactionType
, case when E5TRRF in ('CSH','JNL') then '02 Cash/Journal' else '01 Insurance' end as TransactionGroup
,convert(datetime,EDW_staging.dbo.udfOconv(E5SIDT)) DueDate
,convert(datetime,EDW_staging.dbo.udfOconv(E5DJD1)) EntryDate
,convert(datetime,EDW_staging.dbo.udfOconv(E5FGTD)) TransactionDate
,convert(varchar(50),E5S1NC) collate Latin1_General_CI_AI ParticipantCode
,isnull(partname.NANANM,'') as ParticipantName
,E5TARC-E5TARH-E5E5A7 + (case when allocs.allocamtORIG IS not null then allocs.allocamtORIG else 0 end) BalanceOriginal
,E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) Balance
,isnull(case when ltrim(rtrim(E5TRRF)) in ('CLM','LAE') then E5TARB-E5TARG-E5E5AB-E5E5A9  else  prm.premium end,0) as Premium
,isnull(case when ltrim(rtrim(E5TRRF)) in ('CLM','LAE') then 0  else  prm.premium end,0) as CededPremium
,isnull(comms.commission,0) as Commission
,DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 NumberOfDaysAged
,case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end as AmountAllocatedPostDate
,case when EDW_staging.dbo.udfOconv(E5SIDT) = '01/01/1900' or DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 <= 30 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged0030
,case when EDW_staging.dbo.udfOconv(E5SIDT) <> '01/01/1900' and DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 between 31 and 60 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged3160
,case when EDW_staging.dbo.udfOconv(E5SIDT) <> '01/01/1900' and DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 between 61 and 90 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged6190
,case when EDW_staging.dbo.udfOconv(E5SIDT) <> '01/01/1900' and DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 between 91 and 120 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged91120
,case when EDW_staging.dbo.udfOconv(E5SIDT) <> '01/01/1900' and DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 between 121 and 150 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged121150
,case when EDW_staging.dbo.udfOconv(E5SIDT) <> '01/01/1900' and DATEDIFF(day,EDW_staging.dbo.udfOconv(E5SIDT),@monthEndDate)+1 >150 then E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end) else 0 end as Aged0151
into EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT
from 
AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting 
left outer join AW_SRC.genius_extract.ZSE0DF00_StatisticsHeader
on e0e0cd = e5e0cd
left outer join AW_SRC.genius_extract.ZABLDF00_AccountMaster
on BLMPNB = E5MPNB
left outer join AW_SRC.genius_extract.ZABQDF00_MajorAccountType
on BLOZCD = BQOZCD
left outer join AW_SRC.genius_extract.ZABRDF00_MinorAccountType
on BLO0CD = BRO0CD
left outer join AW_SRC.genius_extract.ZNNADF00_Name Company
on E5N1CD = Company.NANACD 
left outer join AW_SRC.genius_extract.ZNNADF00_Name partname
on E5S1NC = partname.NANACD 
left outer join (select M4MINB ,M4MQNB, M4CNCD company, M4B314 allocamtUSD,M4B312 allocamtORIG  from AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount where M4B320 > @geniusMonthEnd ) allocs
on allocs.company = e5cncd and allocs.M4MINB = e5minb 
left outer join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc on moc.OLD_ORIG_CURR_CD = E5M1CD collate database_default and moc.END_DATE = '12/31/9999'
left outer join AW_SRC.genius_extract.ZUMADF00_Master on E5MANU = MAMANU and E5MASE = mamase
--left outer JOIN AW_SRC.genius_extract.ZSE2DF00_StatisticsSection ZSE2 ON E5E0CD = ZSE2.E2E0CD 
left outer join (select sum(E3E3A1) as premium,E3E0CD,E3E6CD from AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount where E3AMCD ='prm' group by E3E0CD,E3E6CD) prm
on E5E0CD = prm.E3E0CD and E5E6CD = prm.E3E6CD 
left outer join (select sum(E3E3A1) as commission, E3E0CD,E3E6CD from AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount inner join AW_SRC.genius_extract.ICRUREP_INCASRevenueCode on IAAMCD = E3AMCD where IAEXFG = 'Y' group by E3E0CD,E3E6CD) comms
on E5E0CD = comms.E3E0CD and E5E6CD = comms.E3E6CD 
left outer join edw_staging.dbo._USBranchMappings usb on usb.Branch = BLMABN

left outer join (select distinct mp.plcy_nbr,PLCY_PROD_DEPT_NAME,plcy_prod_dept_cd,PLCY_LOB_CD,PLCY_LOB_NAME from EDW_PREPROD.dbo.map_policy_direct mp inner join EDW_PREPROD.dbo.ATT_PLCY_EDW attp on attp.MSTR_PLCY_CD = mp.MSTR_PLCY_CD where attp.POLICY_SOURCE = 'GENIUS') mpd on MAPORF collate database_default = mpd.PLCY_NBR 
left outer join (select distinct G0E0CD, fafamr, fafatl from AW_SRC.genius_extract.ZKG0DF00_ClaimTransHeader left outer join AW_SRC.genius_extract.ZKFADF00_ClaimMaster on g0fano = FAFANO ) clm ON clm.G0E0CD = E0E0CD 
left outer join (select distinct plcy_nbr,plcy_type_name, plcy_type_cd from edw_preprod.dbo.MAP_POLICY_RI) mpr on mpr.plcy_nbr = ltrim(rtrim(E5TAQR)) collate database_default


--left outer join EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT pd on pd.[Product Department Code] = MAMAC1 collate database_default
--left outer join EDW_PREPROD.dbo.LOOKUP_POLICY_LOB lob on lob.[LOB Code] =ZSE2.E2C2CD collate database_default
where 1=1 and
--BLCNCD = 'awsw' and -- allocation company
--BLMABN = 'SWITZER' and 
BLOZCD <> 'P&L' and
BLO0CD <> 'BNK' and
BLMHCD <> 'WOFF' and
BLO0CD = 'RI' and
E5SQTX <= @accountingPeriod 
--E5N1CD = 'mace0002' 
 and (E5TARB-E5TARG-E5E5AB- E5E5A9 + (case when allocs.allocamtUSD IS not null then allocs.allocamtUSD else 0 end)) <> 0
 
 --and E5S1NC = 'ZURI0018' and BLCNCD = 'awac'
-- E5TARI <> '2' -- fully allocated
-- E5MINB
--  in (
--  '2653024',
--'2940617',
--'2941915',
--'2947482',
--'2948957',
--'2950356')
--and E5TAQV in (
--'848692',
--'920913',
--'1160303',
--'2900746',
--'2900747',
--'1227175',
--'2919983',
--'2943737',
--'2944120')
order by 1,2,7,8 

/*
select sum(E3E3A1) from AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount where --E5E0CD = E3E0CD and E5E6CD = E3E6CD and
e3e0cd = '371167' and E3E6CD = '2' and E3AMCD in ('prm','rnd')

select sum(E3E3A1),e3amcd from AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount 
inner join AW_SRC.genius_extract.ICRUREP_INCASRevenueCode on IAAMCD = E3AMCD
where --E5E0CD = E3E0CD and E5E6CD = E3E6CD and
e3e0cd = '375997' and E3E6CD = '2' 
--and IAEXFG = 'Y'
group by E3AMCD

select * from AW_SRC.genius_extract.ICRUREP_INCASRevenueCode
order by IAAMCD

where IAEXFG = 'Y'


select * from AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting
where E5TAQV = '2919983'

-- future allocs

select
M4MINB 
,M4MQNB
, M4CNCD company
, M4B314 allocamt
 from AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount
where m4cncd = 'awau'
and M4B320 > '1131129'


*/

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


