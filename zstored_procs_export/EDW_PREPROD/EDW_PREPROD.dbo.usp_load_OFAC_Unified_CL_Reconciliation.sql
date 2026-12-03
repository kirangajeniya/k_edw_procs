-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_Unified_CL_Reconciliation


CREATE PROCEDURE [dbo].[usp_load_OFAC_Unified_CL_Reconciliation]	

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
	@PrevRecRunId int = (select max(RecRunId) from [EDW_PREPROD].[dbo].[OFAC_UNIFIED_CL_REC_RESULTS] (nolock) );

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	Begin Transaction;

---comment before commit (only for inline running)
--declare @PrevRecRunId int = (select max(RecRunId) from [EDW_PREPROD].[dbo].[OFAC_UNIFIED_CL_REC_RESULTS] (nolock));
IF (@PrevRecRunId IS NULL) 
BEGIN
	SET @PrevRecRunId = 0	--for first time
END
declare @CurrRecRunId int = @PrevRecRunId + 1
declare @RecRunDate date = Convert(date,GETUTCDATE(),120)
declare @RecType varchar(100) = 'CL_REC2_FEED_VS_VENDOR_DATA'
declare @RecSeparator varchar(500) = '**********************************************************************************************************'
declare @GlobalFeedName varchar(200) = 'Global_Feed' 
declare @SGPFeedName varchar(200) = 'Singapore_Feed' 
declare @LBFeedName varchar(200) = 'Lloyds_Brussels_Feed' 

-----Deleting the older data
Delete from dbo.[OFAC_UNIFIED_CL_REC_RESULTS] where isDeleted = 1 ;
Delete from dbo.[OFAC_UNIFIED_CL_REC_RESULTS] where [DATECREATED] < GETUTCDATE()-180;

----------------Temp table for company codes (cte replacement)
IF OBJECT_ID('tempdb..[#temp_cl_rec2_companycode]') IS NOT NULL DROP TABLE #temp_cl_rec2_companycode
CREATE TABLE #temp_cl_rec2_companycode (
	FeedName	varchar(200) NULL,
	CompanyCode varchar(1000) NULL		
)

-----GLOBAL
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'GLOBAL_Feed1', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Default'
	EXCEPT
	Select distinct 'GLOBAL_Feed1', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1

-----
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'GLOBAL_Feed2', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1
	EXCEPT
	Select distinct 'GLOBAL_Feed2', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Default'	

-----SGP
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'SGP_Feed1', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Singapore Stand-Alone'
	EXCEPT
	Select distinct 'SGP_Feed1', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1 and feedname='Singapore_feed'

-----
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'SGP_Feed2', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1 and feedname='Singapore_feed'
	EXCEPT
	Select distinct 'SGP_Feed2', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Singapore Stand-Alone'	

-----LB
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'LB_Feed1', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Default' and Datasetname='Lloyds Brussels Stand-Alone'
	EXCEPT
	Select distinct 'LB_Feed1', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1 and feedname='Lloyds_feed'

-----
insert into #temp_cl_rec2_companycode (FeedName, CompanyCode)
	Select distinct 'LB_Feed2', companycode from ofac_entity_master (nolock) where isactive=1 and iscurrent=1 and feedname='Lloyds_feed'
	EXCEPT
	Select distinct 'LB_Feed2', companycode from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Default' and Datasetname='Lloyds Brussels Stand-Alone'	


------------------------------------------------------------------------headers

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage)
values (@CurrRecRunId, @RecRunDate, @RecType, 'REC2: Active in Compliance Link Vendor Site vs Active in OFAC Unified Table') 

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------counts global

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'OFAC Active Record Count:',
	(Select count(distinct companycode) from ofac_entity_master (nolock) where isactive=1 and iscurrent=1))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'CL Active Case Search Report Record Count:',
	(Select count(distinct companycode) from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Default'))

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'Unmatched CompanyCode Count (Present in CL Report but missing/deactivated in OFAC):',
	(Select count(distinct companycode) from #temp_cl_rec2_companycode where feedname = 'GLOBAL_Feed1'))

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'Unmatched CompanyCode count (Present in OFAC but missing/deactivated in CL Report):',
	(Select count(distinct companycode) from #temp_cl_rec2_companycode where feedname = 'GLOBAL_Feed2'))

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------counts SGP

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'OFAC Active Record Count:',
	(Select count(distinct companycode) from ofac_entity_master  (nolock) where isactive=1 and iscurrent=1 and feedname='Singapore_feed'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'CL Active Case Search Report Record Count:',
	(Select count(distinct companycode) from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Singapore Stand-Alone'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'Unmatched CompanyCode count (Present in CL Report but missing/deactivated in OFAC):',
	(Select count(distinct companycode) from #temp_cl_rec2_companycode where feedname = 'SGP_Feed1'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'Unmatched CompanyCode count (Present in OFAC but missing/deactivated in CL Report):',
	(Select count(distinct companycode) from #temp_cl_rec2_companycode where feedname = 'SGP_Feed2'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------counts LB

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'OFAC Active Record Count:',
	(Select count(distinct companycode) from ofac_entity_master  (nolock) where isactive=1 and iscurrent=1 and feedname='Lloyds_feed'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'CL Active Case Search Report Record Count:',
	(Select count(distinct companycode) from ofac_unified_compliance_link_data (nolock) where isactive='A' and Datasetname='Lloyds Brussels Stand-Alone'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'Unmatched CompanyCode count (Present in CL Report but missing/deactivated in OFAC):',
	(Select count(distinct companycode)  from #temp_cl_rec2_companycode where feedname = 'LB_Feed1'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, RecordCount)
values (@CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'Unmatched CompanyCode count (Present in OFAC but missing/deactivated in CL Report):',
	(Select count(distinct companycode)  from #temp_cl_rec2_companycode where feedname = 'LB_Feed2'))	

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------actual delta company codes - global
         
insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'Unmatched CompanyCode List (Present in CL Report but missing/deactivated in OFAC):',
	companycode from #temp_cl_rec2_companycode where feedname = 'GLOBAL_Feed1'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @GlobalFeedName, 'Unmatched CompanyCode List (Present in OFAC but missing/deactivated in CL Report):',
	companycode from #temp_cl_rec2_companycode where feedname = 'GLOBAL_Feed2'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------actual delta company codes - SGP
--**************** 
insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'Unmatched CompanyCode List (Present in CL Report but missing/deactivated in OFAC):',
	companycode from #temp_cl_rec2_companycode where feedname = 'SGP_Feed1'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @SGPFeedName, 'Unmatched CompanyCode List (Present in OFAC but missing/deactivated in CL Report):',
	companycode from #temp_cl_rec2_companycode where feedname = 'SGP_Feed2'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

------------------actual delta company codes - LB

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'Unmatched CompanyCode List (Present in CL Report but missing/deactivated in OFAC):',
	companycode from #temp_cl_rec2_companycode where feedname = 'LB_Feed1'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, FeedName, RecMessage, CompanyCode)
	Select distinct @CurrRecRunId, @RecRunDate, @RecType, @LBFeedName, 'Unmatched CompanyCode List (Present in OFAC but missing/deactivated in CL Report):',
	companycode from #temp_cl_rec2_companycode where feedname = 'LB_Feed2'

insert into OFAC_UNIFIED_CL_REC_RESULTS (RecRunId, RecRunDate, RecType, RecMessage) values (@CurrRecRunId, @RecRunDate, @RecType, @RecSeparator)

/*
-------------------------------------final query out (moved to separate data task in ssis)
select RecRunDate, RecType, FeedName, RecMessage, isnull(CompanyCode,'') as CompanyCode, 
	isnull(convert(varchar(25), RecordCount),'') as RecordCount
from 
	OFAC_UNIFIED_CL_REC_RESULTS (nolock) 
where 
	RecRunId = (select max(RecRunId) from OFAC_UNIFIED_CL_REC_RESULTS) and isdeleted = 0
order by RecRecordId

-----simple select just to compare
--SELECT * from OFAC_UNIFIED_CL_REC_RESULTS (nolock) where RecRunId = (select max(RecRunId) from OFAC_UNIFIED_CL_REC_RESULTS) order by RecRecordId
*/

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

