-- Database: ETL
-- Schema: dbo
-- Procedure: update_day_attributes

--DROP PROCEDURE [dbo].[update_day_attributes]
CREATE PROCEDURE [dbo].[update_day_attributes]

AS


 /*****************************************************************************
	**		Name:	dbo.update_day_attributes
	**		Desc:	This stored procedure maintains the etl.dbo.day table.
	**              It is executed daily by the 'update day attributes' job.
	**
	**		Tables:  
	**			etl.dbo.day
	**			insight.dbo.accounting_periods
  **
	**
	**		Date:		    Author:			       Description:
	**		----------	-----------------  ---------------------------------------
	**		?           ?                  Initial version.
  **		05/23/2014	Robert Mc Gonigle  Added code to update the new 'accounting period' fields.
	**
	******************************************************************************/
	
begin 
  set nocount on ;
  set transaction isolation level read uncommitted ;

  -- declare generic parameters --
  declare @vs_process_name varchar(100), @vs_object_name varchar(75),
          @vn_last_processed_day_key bigint,
          @vdt_process_start_datetime datetime,
          @vdt_process_end_datetime datetime,
          @vn_rows_processed bigint,
          @vdt_data_datetime datetime,
          @vs_user_message varchar(8000),
          @vn_error int,
          @vn_error_severity int,
          @vn_error_state INT
          

  set @vn_error = 0
  set @vs_process_name = 'update_day_attributes'
  set @vs_object_name = 'day'
  set @vdt_process_start_datetime = current_timestamp

  -- declare job specific variables --
  declare @vn_today int, @vdt_this_date datetime, @vs_iname sysname, @vs_sql nvarchar(255);
  set @vdt_this_date = getdate();
  set @vn_today = dbo.get_day_key(@vdt_this_date);

  select @vn_last_processed_day_key = dbo.get_last_processed_event_id(@vs_process_name);

  if @vn_last_processed_day_key < @vn_today
  
  begin try
    -- update the attribute fields on the DAY table --
    update [day] 
    set last_28_days = case when day_key between @vn_today-28 and @vn_today-1 then 1 else 0 end,
        last_7_days = case when day_key between @vn_today-7 and @vn_today-1 then 1 else 0 end,
        last_3_months = case when day_key between dbo.get_day_key(dateadd(m,-3,@vdt_this_date)) 
                               and dbo.get_day_key(dateadd(d,-1,@vdt_this_date)) then 1 else 0 end,
        last_month = case when year_month = year(@vdt_this_date) * 100 + month(dateadd(m,-1,@vdt_this_date)) then 1 else 0 end,
        yesterday = case when day_key = @vn_today-1 then 1 else 0 end,
        mtd = case when year_month = year(@vdt_this_date) * 100 + month(dateadd(m,-1,@vdt_this_date)) and day_key < @vn_today then 1 else 0 end,
        last_14_days = case when day_key between @vn_today-14 and @vn_today-1 then 1 else 0 end,
        last_x_weekdays = case when day_key <= @vn_today-1 and day_key >= @vn_today-(255*7) and (day_key % 7) = ((@vn_today-1) % 7) 
                               then floor(((@vn_today-1) - day_key)/7.0)+1 else 0 end,
        last_x_weeks = case when day_key <= @vn_today-1 and day_key >= @vn_today-(255*7) then floor(((@vn_today-1) - day_key)/7.0)+1 else 0 end,
        last_30_days = case when day_key between @vn_today-30 and @vn_today-1 then 1 else 0 end,
        today = case when day_key = @vn_today then 1 else 0 end,
        last_30_days_inclusive = case when day_key between @vn_today-29 and @vn_today then 1 else 0 end;

    -- update the 'accounting period' fields on the DAY table --
    UPDATE dy
    SET dy.accounting_period_code = ap.accounting_period_code
       ,dy.accounting_period_name = ap.accounting_period_name
       ,dy.accounting_period_date = ap.accounting_period_date
       ,dy.accounting_period_start_date = ap.accounting_period_start_date
       ,dy.accounting_period_end_date = ap.accounting_period_end_date
       ,dy.days_in_period = ap.days_in_period
       ,dy.is_current_openbox_period = ap.is_current_openbox_period
       ,dy.is_current_tirs_period = ap.is_current_tirs_period
       ,dy.is_current_genius_period = ap.is_current_genius_period
       ,dy.is_current_dragon_period = ap.is_current_dragon_period
       ,dy.accounting_period_close_date = ap.accounting_period_close_date
       ,dy.is_accounting_period_start = CASE WHEN dy.sql_date = ap.accounting_period_start_date THEN 1 ELSE 0 END
       ,dy.is_accounting_period_end = CASE WHEN dy.sql_date = ap.accounting_period_end_date THEN 1 ELSE 0 END
       ,dy.is_accounting_period_close = CASE WHEN dy.sql_date = ap.accounting_period_close_date THEN 1 ELSE 0 END
    FROM etl.dbo.day dy
    JOIN Insight.dbo.accounting_periods ap
    ON dy.accounting_period_key = ap.accounting_period_key    
    
    set @vn_rows_processed = rowcount_big();

    -- get a list of the non-clustered indexes on the DAY table --
    declare cIdx cursor local for
      select i.name
      from sys.tables t (nolock)
        inner join sys.schemas s (nolock) on s.schema_id = t.schema_id and s.name = 'dbo'
        inner join sys.indexes i (nolock) on i.object_id = t.object_id and i.type_desc <> 'CLUSTERED'
      where t.name = 'day'

    -- rebuild the indexes on the DAY table --
    open cIdx;
    fetch next from cIdx into @vs_iname;
    while @@fetch_status = 0
    begin
      set @vs_sql = 'ALTER INDEX ' + @vs_iname + ' ON dbo.day REBUILD';
      exec sp_executesql @vs_sql;
      fetch next from cIdx into @vs_iname;
    end;
    close cIdx;
    deallocate cIdx;

    set @vdt_process_end_datetime = current_timestamp;
	SELECT @vdt_data_datetime = dbo.get_sql_date(@vn_today)

    exec etl.dbo.update_etl_controller  @ps_process_name = @vs_process_name,
        @pdt_data_datetime = @vdt_data_datetime, -- datetime
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_rows_processed = @vn_rows_processed,
        @pn_error_number = @vn_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_today, -- bigint
        @pn_max_external_event_id =@vn_today
     
  end try
  
  begin catch
    /*Log the process to the etl_controller table:*/
    set @vdt_process_end_datetime = current_timestamp
    set @vn_error = error_number()
    set @vn_error_severity = error_severity() ;
    set @vn_error_state = error_state() ;
    
    set @vs_user_message = 'Error: Updating ' + @vs_object_name + ' for date = ' + ISNULL(CAST(@vdt_this_date AS VARCHAR), 'NULL') + '.' ;
        
        exec etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pdt_data_datetime = @vdt_data_datetime, -- datetime
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_rows_processed = @vn_rows_processed,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_audit_key = @vn_today -- bigint
       

    /*Log the error into the error_log table */
    exec etl.dbo.insert_error_log
			@process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW'  

    /*Still need to raise the Error back to SQL Agent*/
    set @vs_user_message = @vs_user_message + ' ' + error_message() ;
    print @vs_user_message ; 
    raiserror ( @vs_user_message, @vn_error_severity, @vn_error_state )
  
  end catch

end;

