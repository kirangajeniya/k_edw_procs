-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_genius_limits


CREATE PROCEDURE SSIS.usp_llyds_lookup_genius_limits
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_llyds_lookup_genius_limits as select
	**		Desc:	Populate table lloyds.tbl_lookup_genius_limits for Genius limits
	**		Tables:  
	**			lloyds.tbl_lookup_genius_limits
	**	 	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		08/08/2011	Rohit Motiani 	Populate  Look table for Genius Limits
	**		08/16/2011	Rohit Motiani 	Added comments to joins
	**		05/09/2017	xxx				Added LLYBDA
			2021-06-08	Gray Eastaugh	Changed to use EDW2 tables instead of legacy Kalido att tables
	
	**		07/15/2021	Tom Pickrell	Use temp table for Written_Line_Percent update for optimization
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			TRUNCATE TABLE SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits

			INSERT INTO SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits
			   (
				   policy_section_detail_code
				   ,policy_number
				   ,limit_original_currency
				   ,exposure_original
				   ,limit_original
				   ,excess_original
				   ,exposure_usd
				   ,limit_usd
				   ,excess_usd
				   ,limit_exchange_rate
				   ,written_line_percent
			   )

			SELECT MP.MSTR_PLCY_CD_2 AS PolicySectionDetailCode
			,MP.PLCY_NBR AS PolicyNumber
			,SD_ORIG_CURR AS LimitOriginalCurrency
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT ELSE SECT.OCC_LIMIT END AS ExposureOriginal
			,CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF ELSE SECT.OCC_PART_OF END AS LimitOriginal
			,CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH ELSE SECT.OCC_ATTACH END AS ExcessOriginal
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT*AGG_LIAB_EXCH_RT ELSE SECT.OCC_LIMIT*OCC_EXCH_RT END AS ExposureOriginalUSD
			,CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF*AGG_LIAB_EXCH_RT ELSE SECT.OCC_PART_OF*OCC_EXCH_RT END AS LimitOriginalUSD
			,CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH*AGG_LIAB_EXCH_RT ELSE SECT.OCC_ATTACH*OCC_EXCH_RT END AS ExcessUSD
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_EXCH_RT ELSE SECT.OCC_EXCH_RT END AS LimitROE
			,0 AS WrittenLnPct
			FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP--map policy
			JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT ---on section detail
				ON MP.PLCY_SECT_DET = SECT.BE_ID AND SECT.START_DATE <= getdate() and SECT.END_DATE > getdate()--on current records

			WHERE MP.POLICY_SOURCE = 'GENIUS'--genius policies only  1=1 
			AND MP.PLCY_REC_TYPE_NAME = 'Policy' --record type policy
			AND MP.BRANCH_CD in ('snglyd','LLYSING','LLYMIA' , 'LLYBDA')---singapore lloyds branch
			AND MP.INCEPT__1 >= {ts '2010-01-01 00:00:00.000'}
			AND MP.MSTR_PLCY_CD_2 <> 'Not classified at this level'
			AND SD_ORIG_CURR <> '-9999'
			
			GROUP BY MP.MSTR_PLCY_CD_2
			,MP.PLCY_NBR
			,SD_ORIG_CURR
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT ELSE SECT.OCC_LIMIT END 
			,CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF ELSE SECT.OCC_PART_OF END
			,CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH ELSE SECT.OCC_ATTACH END
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT*AGG_LIAB_EXCH_RT ELSE SECT.OCC_LIMIT*OCC_EXCH_RT END
			,CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF*AGG_LIAB_EXCH_RT ELSE SECT.OCC_PART_OF*OCC_EXCH_RT END
			,CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH*AGG_LIAB_EXCH_RT ELSE SECT.OCC_ATTACH*OCC_EXCH_RT END
			,CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_EXCH_RT ELSE SECT.OCC_EXCH_RT END


			/********************************
			Update written line percentage
			********************************/

			UPDATE SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits
			SET written_line_percent=(exposure_original/limit_original)*100
			WHERE limit_original <> 0--exclude records without limits specified


			UPDATE SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits
			SET written_line_percent=1*100
			WHERE limit_original = 0;--exclude records without limits specified
			
			/**********************************
			 UPDATE with actual written percent where its in genius
			***********************************/
         
			SELECT distinct 
			rtrim(MAPORF) as policynumber, 
			RTRIM(SFMANU) + RTRIM(SFMASE) + RTRIM(SFRKRS) + RTRIM(SFSDSQ) AS PolicySectionReference,
			MYENU1 as written_percent
			into #genius
			FROM 
			src_genius_db.dbo.zucodf00_coverage
			,src_genius_db.dbo.zum0df00
			,src_genius_db.dbo.zumydf00 
			,src_genius_db.dbo.zumadf00_master zuma   
			,SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail sd 
			where 
			zuma.MAMANU = sd.SFMANU AND zuma.MAMASE = sd.SFMASE and 
			COCTCO = 'PREM' and 
			comanu=m0manu and comase=m0mase and        
			corkrs=m0rkrs and cosdsq=m0sdsq and 
			cocvsq=m0cvsq and m0edsg=myedsg and 
			comanu=mamanu and comase= mamase
			and isnull(MYENU1,0) <>0


			update ob 
			set
			Written_Line_Percent = genius.written_percent
			from SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits ob
			inner join #genius genius on ob.Policy_Number=genius.policynumber collate database_default
			and ob.Policy_Section_Detail_Code=genius.policysectionreference collate database_default


						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading table SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits'
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

