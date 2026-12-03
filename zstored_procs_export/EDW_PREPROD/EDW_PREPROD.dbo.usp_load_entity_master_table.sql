-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_entity_master_table


Create   Procedure [dbo].[usp_load_entity_master_table]
As

--------------------------------------------------------------------------------------------------------------
--Name							Description
--------------------------------------------------------------------------------------------------------------
--Mayur Rathi					The procedure is used to create activation and deactivation feed for 
--								global singapore and llyods feed. It also feeds data to Entity Master history table.
--								The entity master history table has teh historic data that is being sent to the Compliance Link.
--								
--------------------------------------------------------------------------------------------------------------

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
	@lastfileuploaddate datetime;
SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;
	SELECT @lastfileuploaddate=Convert(date,lastfileuploaddate,120) FROM dbo.unified_table_delta_load;
	
-------------------------------Moving data to entity master history table----------------------------------------------
Insert into [dbo].[Entity_master_history_table] (
	CompanyLegalName,
	CompanyCode,
    AddressLine1,
    AddressLine2,
    AddressLine3,
    AddressLine4,
    AddressLine5,
    City,
    [State] ,
    Country ,
    ZipCode,
    Iscurrent,
    IsActive,
    feedname,
    System,
    hashvalue
	)
Select 
		CompanyLegalName,
		CompanyCode,
		AddressLine1,
		AddressLine2,
		AddressLine3,
		AddressLine4,
		AddressLine5,
        City,
		[State] ,
		Country ,
		ZipCode,
		Iscurrent,
		IsActive,
		feedname,
        System,
		hashvalue from dbo.entity_master_table;


---------------------------------------------------------------------------------

Truncate table dbo.entity_master_table; 

-------------------------------Activation feed----------------------------------------------

with
cte_uft_data as (
Select [Name],
		Code,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        City,
        [State] ,
        Country ,
        PostalCode,
        Iscurrent,
        IsActive,
        feedname,
        SourceSystem,
		[CreatedTimestamp],
		hashvalue_pii,
		hashvalue2
		from dbo.unified_table where (iscurrent=1 and isactive = 1) 
		and Convert(date,[CreatedTimestamp],120) <=Convert(date,@lastfileuploaddate,120)
		), 

-------------------checking to see if any active record is present in the unified table, if yes do not send data to CL

cte_current_data as (
Select distinct 
        t1.[Name],
		t1.Code,
        t1.Address1,
        t1.Address2,
        t1.Address3,
        t1.Address4,
        t1.Address5,
        t1.City,
        t1.[State] ,
        t1.Country ,
        t1.PostalCode,
        t1.Iscurrent,
        t1.IsActive,
        t1.feedname,
        t1.SourceSystem,
        t1.hashvalue2,
		t1.hashvalue_pii
    From dbo.unified_table t1 left join cte_uft_data on t1.hashvalue2=cte_uft_data.hashvalue2 where t1.iscurrent=1 
		and Convert(date,t1.[CreatedTimestamp],120) > Convert(date,@lastfileuploaddate,120)
		and t1.isactive = 1 and cte_uft_data.hashvalue2 is null  
	) ,

----------------Need to check what was the last update for isactive value for the record (active or deactivate)	

s3 as (
select *, ROW_NUMBER() OVER (Partition BY hashvalue2 order by Updatedtimestamp desc) as Rownum
from dbo.unified_table where Convert(date,[CreatedTimestamp],120) < Convert(date,@lastfileuploaddate,120) 
)
, 

-----------------Checking if the active record was deactivated, if yes then need to sent to CL again.
s4 as (Select cte_current_data.* from cte_current_data left join (select hashvalue2 from s3 where rownum=1 and isactive =0 ) as a on cte_current_data.hashvalue2=a.hashvalue2 
) ,

-----------------check if the latest record has no address change and is active, then do not send to CL
cte_latest_data as (
Select  s4.* from s4 left join (select hashvalue2 from s3 where rownum=1 and iscurrent=0 and isactive = 1 and pii_change='N')as b
on s4.hashvalue2=b.hashvalue2 where b.hashvalue2 is null) ,  


-----------------Checking if the record was already sent to CL as part of Global feed as Global feed has both Singapore and LLyods data as well.
cte_feed_data as (
Select distinct
		cte_latest_data.[Name],
		cte_latest_data.Code,
        cte_latest_data.Address1,
        cte_latest_data.Address2,
		cte_latest_data.Address3,
        cte_latest_data.Address4,
        cte_latest_data.Address5,
        cte_latest_data.City,
        cte_latest_data.[State] ,
        cte_latest_data.Country ,
		cte_latest_data.PostalCode,
        cte_latest_data.Iscurrent,
        cte_latest_data.IsActive,
        case 
		 when cte_latest_data.hashvalue_pii =cte_uft_data.hashvalue_pii and Convert(date,cte_uft_data.[CreatedTimestamp],120) <= Convert(date,@lastfileuploaddate,120)
		 and cte_uft_data.iscurrent=1 and cte_uft_data.isactive=1 then 'Only_' + cte_latest_data.feedname -- Records that do not need to go to Global feed.
		 else cte_latest_data.feedname -- Records to be sent to Global feed.
		 end as feedname,
        cte_latest_data.SourceSystem,
        cte_latest_data.hashvalue_pii 
		from  cte_latest_data
		left join cte_uft_data on cte_latest_data.hashvalue_pii = cte_uft_data.hashvalue_pii) ,

----------------Get a list of all the distinct addresses for a given companycode, feedname and Sourcesystem----------------------------------------------------

cte_distinct_record as(
Select distinct
        MAX([Name]) as Name,
		Code,
        MAX(Address1) as Address1,
        MAX(Address2) as Address2,
        MAX(Address3) as Address3,
        MAX(Address4) as Address4,
        MAX(Address5) as Address5,
        MAX(City) as City,
        MAX([State] ) as [State],
        MAX(Country) as Country,
        MAX(PostalCode) as PostalCode,
        MAX(Iscurrent) as Iscurrent,
        MAX(IsActive) as IsActive,
        feedname,
        SourceSystem,
        MAX(hashvalue_pii) as hashvalue_pii
			FROM cte_feed_data where cte_feed_data.feedname not in ('Only_Global_feed') --Ignore only_global_feed as the information would be sent already to CL with the precious record
            group by Code,SourceSystem,feedname),

---------------------------Get data from entity_master_history_table with partition on Companycode,system,feedname-------------------------------------    
cte_emht as
		(select *, ROW_NUMBER() OVER (Partition BY Companycode,system,feedname order by CreatedTimestamp desc) as Rownum
		from dbo.Entity_master_history_table ),

-------------------------Get the latest record for a Companycode,system,feedname from entity_master_history_table---------------------------------------
cte_emht_latest as(
		Select * from cte_emht where rownum=1),

-------------------------Get a list of records that are not already sent to Compliane Link------------------------------------------------
cte_final as (

			Select * from cte_distinct_record 
			except
			select CompanyLegalName,
					Companycode,
					AddressLine1,
					AddressLine2,
					AddressLine3,
					AddressLine4,
					AddressLine5,
					City,
					[State] ,
					Country ,
					ZipCode,
					Iscurrent,
					IsActive,
					feedname,
					System,
					hashvalue
			 from cte_emht_latest where isactive=1 and iscurrent=1 )

Insert into dbo.entity_master_table (
    CompanyLegalName,
	CompanyCode,
    AddressLine1,
    AddressLine2,
    AddressLine3,
    AddressLine4,
    AddressLine5,
    City,
    [State] ,
    Country ,
    ZipCode,
    Iscurrent,
    IsActive,
    feedname,
    System,
    hashvalue
)
Select distinct
        ([Name]),
		Code,
        (Address1),
        (Address2),
        (Address3),
        (Address4),
        (Address5),
        (City),
        ([State] ),
        (Country) ,
        (PostalCode),
        (Iscurrent),
        (IsActive),
        feedname,
        SourceSystem,
        (hashvalue_pii)
			FROM cte_final ; 

-------------------------------Deactivation feed----------------------------------------------

---------------Need to get all the active records current till day before

with
cte_uft as (
Select [Name],
		Code,
        Address1,
        Address2,
        Address3,
        Address4,
        Address5,
        City,
        [State] ,
        Country ,
        PostalCode,
        Iscurrent,
        IsActive,
        feedname,
        SourceSystem,
		[CreatedTimestamp],
		hashvalue_pii,
		hashvalue2
		from dbo.unified_table where iscurrent=1 and isactive = 1
), 
------------------------------Check if the deactivate records have any current active records in unified table. If yes do not send to Compline Link.
cte_current_deactivated_data as (
Select distinct 
        t1.[Name],
		t1.Code,
        t1.Address1,
        t1.Address2,
        t1.Address3,
        t1.Address4,
        t1.Address5,
        t1.City,
        t1.[State] ,
        t1.Country ,
        t1.PostalCode,
        t1.Iscurrent,
        t1.IsActive,
        t1.feedname,
        t1.SourceSystem,
        t1.hashvalue2,
		t1.hashvalue_pii
    From dbo.unified_table t1 left join cte_uft on cte_uft.code=t1.code and cte_uft.feedname=t1.feedname 
	where t1.iscurrent=1 and t1.isactive = 0 and cte_uft.code is null
	and Convert(date,t1.[UpdatedTimestamp],120) > Convert(date,@lastfileuploaddate,120) 
	
),
-----------------Checking if the record was already sent to CL as part of Global feed as Global feed has both Singapore and LLyods data as well.
cte_final as (
Select distinct
		cte_current_deactivated_data.[Name],
		cte_current_deactivated_data.Code,
        cte_current_deactivated_data.Address1,
        cte_current_deactivated_data.Address2,
		cte_current_deactivated_data.Address3,
        cte_current_deactivated_data.Address4,
        cte_current_deactivated_data.Address5,
        cte_current_deactivated_data.City,
        cte_current_deactivated_data.[State] ,
        cte_current_deactivated_data.Country ,
		cte_current_deactivated_data.PostalCode,
        cte_current_deactivated_data.Iscurrent,
        cte_current_deactivated_data.IsActive,
        case 
		 when cte_current_deactivated_data.hashvalue_pii =cte_uft.hashvalue_pii
		 and cte_uft.iscurrent=1 and cte_uft.isactive=1 then 'Only_' + cte_current_deactivated_data.feedname -- Records that do not need to go to Global feed.
		 else cte_current_deactivated_data.feedname -- Records to be sent to Global feed.
		 end as feedname,
        cte_current_deactivated_data.SourceSystem,
        cte_current_deactivated_data.hashvalue_pii 
		from  cte_current_deactivated_data
		left join cte_uft on cte_current_deactivated_data.hashvalue_pii = cte_uft.hashvalue_pii)

Insert into dbo.entity_master_table (
    CompanyLegalName,
	CompanyCode,
    AddressLine1,
    AddressLine2,
    AddressLine3,
    AddressLine4,
    AddressLine5,
    City,
    [State] ,
    Country ,
    ZipCode,
    Iscurrent,
    IsActive,
    feedname,
    System,
    hashvalue
)
		Select distinct
        MAX([Name]),
		Code,
        MAX(Address1),
        MAX(Address2),
        MAX(Address3),
        MAX(Address4),
        MAX(Address5),
        MAX(City),
        MAX([State]) ,
        MAX(Country ),
        MAX(PostalCode),
        MAX(Iscurrent),
        MAX(IsActive),
        feedname,
        SourceSystem,
        MAX(hashvalue_pii)
    From cte_final where cte_final.feedname not in ('Only_Global_feed')
    group by Code,SourceSystem,feedname;  --Ignore only_global_feed as the information would be active for any other 

	----------------------------------------------------------------------------------------------------------------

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

