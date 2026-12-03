-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_kalido_postbuild


CREATE PROCEDURE [dbo].[usp_kalido_postbuild]
AS 

	/*****************************************************************************

			performs index and stat creations on the kalido tables if they do not exist
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		11/30/12	rmm				ver 1
	**		3/21/13		rmm				added Map_Time stats
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
		


if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_start_date ' and object_id = object_id(N'[edw_preprod].[dbo].[map_time]'))
create statistics missing_stats_start_date on EDW_PREPROD.dbo.map_time (start_date)


if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_END_DATE' and object_id = object_id(N'[edw_preprod].[dbo].[map_time]'))
create statistics missing_stats_END_DATE on EDW_PREPROD.dbo.map_time (END_DATE)


if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_MONTH_' and object_id = object_id(N'[edw_preprod].[dbo].[map_time]'))
create statistics missing_stats_MONTH_ on EDW_PREPROD.dbo.map_time (MONTH_)





/****** Object:  Index [idx_cognos_report]    Script Date: 03/21/2013 10:16:21 ******/
IF  not EXISTS (SELECT * FROM edw_preprod.sys.indexes WHERE object_id = OBJECT_ID(N'edw_preprod.[dbo].[MAP_TIME]') AND name = N'idx_cognos_report')
CREATE NONCLUSTERED INDEX [idx_cognos_report] ON edw_preprod.[dbo].[MAP_TIME] 
(
	[DAY_] ASC,
	[MONTH_] ASC
)
INCLUDE ( [BE_ID],
[MONTH_OF_YEAR_CODE],
[YEAR_CODE]) 
WITH (SORT_IN_TEMPDB = on, maxdop = 8) ON [Indexes]



/****** Object:  Index [idx_cognos_report2]    Script Date: 03/21/2013 10:16:21 ******/
IF not EXISTS (SELECT * FROM edw_preprod.sys.indexes WHERE object_id = OBJECT_ID(N'edw_preprod.[dbo].[MAP_TIME]') AND name = N'idx_cognos_report2')
CREATE NONCLUSTERED INDEX [idx_cognos_report2] ON edw_preprod.[dbo].[MAP_TIME] 
(
	[DAY_] ASC
)
INCLUDE ( [BE_ID],
[K2PERIOD_OF_TIME]) 
WITH (SORT_IN_TEMPDB = on, maxdop = 8) ON [Indexes]



/****** Object:  Index [idx_load_gross_premiums]    Script Date: 03/21/2013 10:16:21 ******/
IF not EXISTS (SELECT * FROM edw_preprod.sys.indexes WHERE object_id = OBJECT_ID(N'edw_preprod.[dbo].[MAP_TIME]') AND name = N'idx_load_gross_premiums')
CREATE NONCLUSTERED INDEX [idx_load_gross_premiums] ON edw_preprod.[dbo].[MAP_TIME] 
(
	[BE_ID] ASC,
	[END_DATE] ASC
)
INCLUDE ( [MONTH_CODE]) 
WITH (SORT_IN_TEMPDB = on, maxdop = 8) ON [Indexes]


/****** Object:  Index [missing_index_78279_78278_MAP_TIME]    Script Date: 03/21/2013 10:16:21 ******/
IF not EXISTS (SELECT * FROM edw_preprod.sys.indexes WHERE object_id = OBJECT_ID(N'edw_preprod.[dbo].[MAP_TIME]') AND name = N'missing_index_78279_78278_MAP_TIME')
CREATE NONCLUSTERED INDEX [missing_index_78279_78278_MAP_TIME] ON edw_preprod.[dbo].[MAP_TIME] 
(
	[DAY_CODE] ASC
)WITH (SORT_IN_TEMPDB = on, maxdop = 8) ON [Indexes]







/****** Object:  Statistic [_dta_stat_431090930_3_1]    Script Date: 11/30/2012 12:53:14 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'_dta_stat_431090930_3_1' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW]'))
CREATE STATISTICS [_dta_stat_431090930_3_1] ON [edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW]([END_DATE], [BE_ID])

/****** Object:  Statistic [missing_stat_ASSRD_CD]    Script Date: 11/30/2012 12:53:59 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stat_ASSRD_CD' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_ASSRD]'))
CREATE STATISTICS [missing_stat_ASSRD_CD] ON [edw_preprod].[dbo].[ATT_ASSRD]([ASSRD_CD])

/****** Object:  Statistic [missing_stats_covCode]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_covCode' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_covCode] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([covCode])


/****** Object:  Statistic [missing_stats_OCC_ATTACH]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_OCC_ATTACH' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_OCC_ATTACH] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([OCC_ATTACH])


/****** Object:  Statistic [missing_stats_OCC_DESC_1]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_OCC_DESC_1' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_OCC_DESC_1] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([OCC_DESC_1])


/****** Object:  Statistic [missing_stats_OCC_EXCH_RT]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_OCC_EXCH_RT' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_OCC_EXCH_RT] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([OCC_EXCH_RT])


/****** Object:  Statistic [missing_stats_OCC_LIMIT]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_OCC_LIMIT' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_OCC_LIMIT] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([OCC_LIMIT])


/****** Object:  Statistic [missing_stats_OCC_PART_OF]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_OCC_PART_OF' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_OCC_PART_OF] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([OCC_PART_OF])


/****** Object:  Statistic [missing_stats_PLCY_CD]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_PLCY_CD' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_PLCY_CD] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([PLCY_CD])


/****** Object:  Statistic [missing_stats_PLCY_SECT_DET_CD]    Script Date: 11/30/2012 12:54:29 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_PLCY_SECT_DET_CD' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]'))
CREATE STATISTICS [missing_stats_PLCY_SECT_DET_CD] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]([PLCY_SECT_DET_CD])




 


/****** Object:  Statistic [_dta_stat_1705575518_3_1]    Script Date: 11/30/2012 12:54:55 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'_dta_stat_1705575518_3_1' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DRW]'))
CREATE STATISTICS [_dta_stat_1705575518_3_1] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DRW]([END_DATE], [BE_ID])





/****** Object:  Statistic [missing_stats_ASSMD_DIRECT_CD]    Script Date: 11/30/2012 12:55:24 ******/
if not exists (select * from EDW_PREPROD.SYS.STATS where name = N'missing_stats_ASSMD_DIRECT_CD' and object_id = object_id(N'[edw_preprod].[dbo].[ATT_ASSMD_DIRECT]'))
CREATE STATISTICS [missing_stats_ASSMD_DIRECT_CD] ON [edw_preprod].[dbo].[ATT_ASSMD_DIRECT]([ASSMD_DIRECT_CD])







/****** Object:  Index [idx_vw_drw_map_policy_direct]    Script Date: 11/30/2012 12:56:24 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DRW]') AND name = N'idx_vw_drw_map_policy_direct')
CREATE NONCLUSTERED INDEX [idx_vw_drw_map_policy_direct] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DRW] 
(
	[BE_ID] ASC,
	[END_DATE] ASC
)
INCLUDE ( [BE_NAME],
[PLCY_SECT_CD],
[SECT_STAT],
[SECT_TYPE]) WITH (MAXDOP=8, PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]






/****** Object:  Index [idx_load_policy_details]    Script Date: 11/30/2012 12:56:55 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW]') AND name = N'idx_load_policy_details')
CREATE NONCLUSTERED INDEX [idx_load_policy_details] ON [edw_preprod].[dbo].[ATT_PLCY_SECT_DET_DRW] 
(
	[BE_ID] ASC,
	[END_DATE] ASC
)
INCLUDE ( [OCC_LIMIT],
[OCC_PART_OF],
[OCC_ATTACH],
[OCC_EXCH_RT]) WITH (MAXDOP=8,PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 100) ON [indexes]







/****** Object:  Index [idx_procede_att_assrd]    Script Date: 11/30/2012 12:57:23 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_ASSRD]') AND name = N'idx_procede_att_assrd')
CREATE NONCLUSTERED INDEX [idx_procede_att_assrd] ON [edw_preprod].[dbo].[ATT_ASSRD] 
(
	[END_DATE] ASC
)
INCLUDE ( [ASSRD_CD],
[BE_ID]) WITH (MAXDOP=8,PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [indexes]





/****** Object:  Index [idx_procede_att_cov_edw]    Script Date: 11/30/2012 12:57:43 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_ASSRD]') AND name = N'idx_procede_att_cov_edw')
CREATE NONCLUSTERED INDEX [idx_procede_att_cov_edw] ON [edw_preprod].[dbo].[ATT_ASSRD] 
(
	[END_DATE] ASC,
	[BE_ID] ASC
)
INCLUDE ( [ASSR_RPII_FLG],
[ASSRD_ADDR],
[ASSRD_ADDR_1],
[ASSRD_ADDR_2],
[ASSRD_ADDR_3],
[ASSRD_ADDR_4],
[ASSRD_ADDR_5],
[ASSRD_ADDR_NM],
[ASSRD_ANN_REV],
[ASSRD_CD],
[ASSRD_CTRY],
[ASSRD_D_AND_B],
[ASSRD_FAX_NBR],
[ASSRD_FORTUNE_500],
[ASSRD_LEGAL_NM],
[ASSRD_MKT_CAP],
[ASSRD_NAIC],
[ASSRD_NFP_FLG],
[ASSRD_PHONE_NBR],
[ASSRD_POSTAL_CD],
[ASSRD_REG],
[ASSRD_ST],
[ASSURED_GENERAL_1],
[ASSURED_GENERAL_2],
[ASSURED_TOTAL_REVENUE],
[BE_NAME]) WITH (MAXDOP=8,PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [indexes]





/****** Object:  Index [idx_att_mstr_plcy_drw_1]    Script Date: 11/30/2012 12:58:12 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW]') AND name = N'idx_att_mstr_plcy_drw_1')
CREATE NONCLUSTERED INDEX [idx_att_mstr_plcy_drw_1] ON [edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW] 
(
	[BE_ID] ASC,
	[MSTR_PLCY_CD] ASC
)WITH (MAXDOP=8,PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [indexes]



/****** Object:  Index [idx_vw_drw_map_policy_direct]    Script Date: 11/30/2012 12:58:12 ******/
if not exists (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW]') AND name = N'idx_vw_drw_map_policy_direct')
CREATE NONCLUSTERED INDEX [idx_vw_drw_map_policy_direct] ON [edw_preprod].[dbo].[ATT_MSTR_PLCY_DRW] 
(
	[BE_ID] ASC,
	[END_DATE] ASC
)
INCLUDE ( [BE_NAME],
[MSTR_PLCY_CD]) WITH (MAXDOP=8,PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]



						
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

