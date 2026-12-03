-- Database: NetRateQuotes
-- Schema: map
-- Procedure: build_lookup_policy_number


CREATE PROCEDURE [map].[build_lookup_policy_number]
AS 

	/*****************************************************************************
	**		Name:	[map].[build_lookup_policy_number
	**		Desc:	
	
					creates mapping table and exception report table
					between netrate and map policy direct policy numbers
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/15/13		rmm				ver 1
	**
	**
	******************************************************************************/

    SET NOCOUNT ON

	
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
		
		
		--truncate table map.policynumber
		--truncate table map.policynumber_exception_report 
	 

		-- get all mappings between netrate and map policy direct which match on policy number		
		INSERT  map.policynumber (PLCY_nbr, NetRate_PlcyNbr)
		select  distinct
		PLCY_nbr
		,quotes.PolicyNumber NetRate_PlcyNbr
		 from EDW_PREPROD.dbo.map_policy_direct mpd join NetRateQuotes.reporting.quote quotes
		 on mpd.INCEPT__1 = quotes.EffectiveDate
		  and mpd.EXP__1 = quotes.ExpirationDate
		   inner join netratequotes.reporting.insured insured
		  on insured.insured_id = quotes.insured_id
		and LEFT(PLCY_NBR, LEN(LTRIM(RTRIM(quotes.PolicyNumber)))) = quotes.PolicyNumber collate database_default
		where LEN(LTRIM(RTRIM(quotes.PolicyNumber))) >0
			 and not exists (SELECT PLCY_NBR from NetRateQuotes.map.policynumber p where p.PLCY_nbr = mpd.PLCY_nbr )
 
  
		-- clean exception report for policies which were mapped
		DELETE FROM map.policynumber_exception_report
			where NetRate_PlcyNbr collate database_default in (select NetRate_PlcyNbr from NetRateQuotes.map.policynumber ) 


 

		-- get potential mappings, but may have differences between dates / names
		INSERT map.policynumber_exception_report (PLCY_nbr, ASSRD_NAME, INCEPT__1, EXP__1, NetRate_PlcyNbr, NetRate_Assrd, NetRate_Eff, NetRate_Exp, Notes)
		select  distinct
		PLCY_nbr
		, ASSRD_NAME
		, INCEPT__1
		, EXP__1
		,quotes.PolicyNumber NetRate_PlcyNbr
		,insured.InsuredLastName NetRate_Assrd
		,quotes.EffectiveDate NetRate_Eff
		,quotes.ExpirationDate NetRate_Exp
		,'Matched on Name' Notes
		 from EDW_PREPROD.dbo.map_policy_direct mpd join netratequotes.reporting.insured insured
		   on mpd.ASSRD_NAME  = insured.InsuredLastName collate database_Default
			join NetRateQuotes.reporting.quote quotes
			on quotes.Insured_Id = insured.Insured_Id
			and LEFT(PLCY_NBR, LEN(LTRIM(RTRIM(quotes.PolicyNumber)))) = quotes.PolicyNumber collate database_default
		 where quotes.policynumber not in (
												select netrate_plcynbr from netratequotes.map.policynumber union
												select netrate_plcynbr from netratequotes.map.policynumber_exception_report
											 )
			  and LEN(LTRIM(RTRIM(PolicyNumber))) >0
			  
			  
			  --where LEN(LTRIM(RTRIM(quotes.PolicyNumber))) >0
			--and mpd.PLCY_nbr NOT IN ( select PLCY_nbr from netratequotes.map.policynumber_exception_report)


		-- find policies that only exist in netrate and havent been mapped
		INSERT map.policynumber_exception_report (NetRate_PlcyNbr, NetRate_Assrd,NetRate_Eff, NetRate_Exp, Notes)
			 select distinct 
			 quotes.policynumber 
			,insured.InsuredLastName NetRate_Assrd
			,quotes.EffectiveDate NetRate_Eff
			,quotes.ExpirationDate NetRate_Exp
			 ,'Policy Missing in EDW' Notes
			 from netratequotes.reporting.quote quotes  inner join netratequotes.reporting.insured insured
				on insured.insured_id = quotes.insured_id 
			 where quotes.policynumber not in (
												select netrate_plcynbr from netratequotes.map.policynumber union
												select netrate_plcynbr from netratequotes.map.policynumber_exception_report
											 )
			  and LEN(LTRIM(RTRIM(PolicyNumber))) >0

 

						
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

