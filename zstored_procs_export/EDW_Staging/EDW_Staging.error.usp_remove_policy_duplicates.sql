-- Database: EDW_Staging
-- Schema: error
-- Procedure: usp_remove_policy_duplicates


CREATE PROCEDURE	error.usp_remove_policy_duplicates(
@policy_level int ,
@source_key int 
)
AS 

    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

		DECLARE @staging_table AS VARCHAR(100),
				@delete_stmt AS VARCHAR(1000)
		
		IF EXISTS ( SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#duplicate_codes') )
		BEGIN
				DROP TABLE #duplicate_codes
		END
        
		SELECT	CAST(NULL AS VARCHAR(50)) AS be_cd INTO #duplicate_codes WHERE 1=0 ;

		/*------------policy level 1---------------*/
		IF (@policy_level = 1)
		BEGIN	
		
				--initialize & set variable values
				SET @staging_table = (CASE	WHEN @source_key IN (5,6,7) THEN 'dbo.stg_cbe_policy_premium'
											WHEN @source_key IN (9,10)	THEN 'fgen.policy'
											WHEN @source_key IN (11)	THEN 'websure.policy' 
											ELSE 'do nothing' END) 

				SET @delete_stmt = 'DELETE FROM edw_staging.' + @staging_table +  ' WHERE source_key = '+ CAST(@source_key AS VARCHAR(3)) + ' AND policycode IN (SELECT BE_CD FROM #duplicate_codes)'
				SET @delete_stmt = CASE WHEN @staging_table = 'do nothing' THEN 'SELECT 1' ELSE @delete_stmt END 
				

				--step 1 Clear previously alerted error rows for the source
				DELETE FROM EDW_Staging.error.policy WHERE source_key = @source_key ;

				--step 2 Identify & list duplicate rows in Staging
				INSERT INTO #duplicate_codes (be_cd)		
				SELECT be_cd FROM aw_stg.kalido.att_plcy WHERE source_key = @source_key GROUP BY be_cd HAVING COUNT(be_cd) > 1;

				--step 3 Load the duplicate rows in the error tables
				INSERT INTO EDW_Staging.error.policy
				(be_cd,be_name,mstr_plcy_cd,plcy_endrsmnt_num,masterendorsementstartdate,masterendorsementenddate,kalido_transactiondatetime,plcy_nbr,plcy_renew_of,last_updt_dt,awac_pct_share,comm_p_1,reasoncode
				,cancellationtermscode,productcode,policytermcode,policyformcode,branchcode,policycoveragetypecode,inwardoutwardcode,policytypecode,newrenewalcode,installmentfrequencycode,policystatuscode,policyrecordtypecode
				,countryoforigincode,noofinstallmentscode,employee_underwritercode,employee_uacode,brokercontact_brokercode,brokercontact_origbrokercode,company_brokercode,company_insuredcode
				,company_assuredcode,company_reassuredcode,company_rscbrokercode,company_originatingbrokercode,companycaptivecode,lobcode,incept__1,exp__1,wrttn_dt,uw__1,policyinternalstatuscode,plcy_renew_bus_cd,plcy_assmd_direct_cd,dept_cd
				,skeleton_cd,auth_cd,recvd_dt,bound_dt,quote_dt,pendlit_dt,lineofbusinesscode,puccode,sectioncode,fet_percent,other_percent,tax_percent,comm_percent,rsc_comm_percent,ri_override_percent,ipt_tax_flat_amount,hq_state
				,hq_country,hq_region,lossadjustercode,plcy_admitted_flag,icp,icp_flag,us_business_type,us_business_type_flag,pol_count_type,pol_count_number,adr_level,pgm_pol_revenue,pgm_,pgm_secondary_code,policy_source
				,policy_subproduct,dr,dr_publicflag,dr_reinsuranceonly,dr_subdefenseivo,dr_source,dr_subprogram,dr_typeoforg,dr_typeoforgid,dr_sideadic,dr_aspn,dr_corecraft,dr_goalgroup,dr_plangroup,dr_lineofbusiness,dr_leadgroup
				,dr_statuscomments,dr_submissionid,source_key,sif_oif,errordescription,insert_datetime)

				SELECT
				 be_cd,be_name,mstr_plcy_cd,plcy_endrsmnt_num,masterendorsementstartdate,masterendorsementenddate,kalido_transactiondatetime,plcy_nbr,plcy_renew_of,last_updt_dt,awac_pct_share,comm_p_1,reasoncode
				,cancellationtermscode,productcode,policytermcode,policyformcode,branchcode,policycoveragetypecode,inwardoutwardcode,policytypecode,newrenewalcode,installmentfrequencycode,policystatuscode,policyrecordtypecode
				,countryoforigincode,noofinstallmentscode,employee_underwritercode,employee_uacode,brokercontact_brokercode,brokercontact_origbrokercode,company_brokercode,company_insuredcode
				,company_assuredcode,company_reassuredcode,company_rscbrokercode,company_originatingbrokercode,companycaptivecode,lobcode,incept__1,exp__1,wrttn_dt,uw__1,policyinternalstatuscode,plcy_renew_bus_cd,plcy_assmd_direct_cd,dept_cd
				,skeleton_cd,auth_cd,recvd_dt,bound_dt,quote_dt,pendlit_dt,lineofbusinesscode,puccode,sectioncode,fet_percent,other_percent,tax_percent,comm_percent,rsc_comm_percent,ri_override_percent,ipt_tax_flat_amount,hq_state
				,hq_country,hq_region,lossadjustercode,plcy_admitted_flag,icp,icp_flag,us_business_type,us_business_type_flag,pol_count_type,pol_count_number,adr_level,pgm_pol_revenue,pgm_,pgm_secondary_code,policy_source
				,policy_subproduct,dr,dr_publicflag,dr_reinsuranceonly,dr_subdefenseivo,dr_source,dr_subprogram,dr_typeoforg,dr_typeoforgid,dr_sideadic,dr_aspn,dr_corecraft,dr_goalgroup,dr_plangroup,dr_lineofbusiness,dr_leadgroup
				,dr_statuscomments,dr_submissionid,source_key,sif_oif,'duplicate codes' AS errordescription,GETDATE() AS insert_datetime 
				FROM AW_STG.kalido.att_plcy
				WHERE source_key = @source_key AND be_cd IN (SELECT be_cd FROM #duplicate_codes);

				--step 4 Delete the duplicate rows in the staging tables
				EXEC (@delete_stmt) ;

		END

		/*------------policy level 2---------------*/
		IF (@policy_level = 2)
		BEGIN	
		
				--initialize & set variable values
				SET @staging_table = (CASE	WHEN @source_key IN (5,6,7) THEN 'dbo.stg_cbe_section_premium'
											WHEN @source_key IN (9,10)	THEN 'fgen.section'
											WHEN @source_key IN (11)	THEN 'websure.section' 
											ELSE 'do nothing' END) 

				SET @delete_stmt = 'DELETE FROM edw_staging.' + @staging_table +  ' WHERE source_key = '+ CAST(@source_key AS VARCHAR(3)) + ' AND sectioncode IN (SELECT be_cd FROM #duplicate_codes)'
				SET @delete_stmt = CASE WHEN @staging_table = 'do nothing' THEN 'SELECT 1' ELSE @delete_stmt END 
				PRINT @delete_stmt

				--step 1 Clear previously alerted error rows for the source
				DELETE FROM edw_staging.error.section WHERE source_key = @source_key ;

				--step 2 Identify & list duplicate rows in staging
				INSERT INTO #duplicate_codes
				SELECT sect_cd FROM aw_stg.kalido.att_plcy_sect WHERE source_key = @source_key GROUP BY sect_cd HAVING COUNT(sect_cd) > 1;

				--step 3 Load the duplicate rows in the error tables
				INSERT INTO edw_staging.error.section (plcy_cd,sect_cd,be_name,sect_stat,sect_type,sect_st_dt,source_key,errordescription,insert_datetime)
				SELECT plcy_cd,sect_cd,be_name,sect_stat,sect_type,sect_st_dt,source_key,'duplicate codes' AS errordescription,GETDATE() AS insert_datetime 
				FROM AW_STG.kalido.att_plcy_sect WHERE source_key = @source_key AND sect_cd IN (SELECT be_cd FROM #duplicate_codes);

				--step 4 Delete the duplicate rows in the staging tables
				EXEC (@delete_stmt) ;

		END

		/*------------policy level 3---------------*/
		IF (@policy_level = 3)
		BEGIN	
		
				--initialize & set variable values
				SET @staging_table = (CASE	WHEN @source_key IN (5,6,7) THEN 'dbo.stg_cbe_sectiondetail_premium'
											WHEN @source_key IN (9,10)	THEN 'fgen.sectiondetail'
											WHEN @source_key IN (11)	THEN 'websure.sectiondetail' ELSE 'do nothing' END) 

				SET @delete_stmt = 'DELETE FROM EDW_Staging.' + @staging_table +  ' WHERE source_key = '+ CAST(@source_key AS VARCHAR(3)) + ' AND sectiondetailcode IN (SELECT be_cd FROM #duplicate_codes)'
				SET @delete_stmt = CASE WHEN @staging_table = 'do nothing' THEN 'SELECT 1' ELSE @delete_stmt END 
				PRINT @delete_stmt

				--step 1 Clear previously alerted error rows for the source
				DELETE FROM EDW_Staging.error.sectiondetail WHERE source_key = @source_key ;

				--step 2 Identify & list duplicate rows in Staging
				INSERT INTO #duplicate_codes (be_cd)		
				SELECT be_cd FROM AW_STG.kalido.att_plcy_sect_det WHERE source_key = @source_key GROUP BY be_cd HAVING COUNT(be_cd) > 1;

				--step 3 Load the duplicate rows in the error tables
				INSERT INTO edw_staging.error.sectiondetail
				(
				PolicyCode,SectionCode,be_cd,be_name,MSTR_PLCY_CD,SIR_TRIGGER_TEXT,AAL_TEXT,PLCY_SD_END_NBR,SectionDetailEndorsementStartDate,SectionDetailEndorsementEndDate,
				Kalido_TransactionDateTime,TIV,TIV_EXCH_RT,OCC_LIMIT,OCC_EXCH_RT,AGG_LIAB_LIMIT,AGG_LIAB_EXCH_RT,AGG_SUBLIMIT_AMT,AGG_SUBLIMIT_EXCH_RT,ProductCode,LOBCode,INDUSTRY_CLASS,PUCCode,PLCY_SD_RSK_LOC_CD,
				PLCY_SD_AREA_2_CD,PLCY_SD_AREA_3_CD,SD_ORIG_CURR,source_key,errordescription,insert_datetime
				)
				SELECT PolicyCode,SectionCode,be_cd,be_name,MSTR_PLCY_CD,SIR_TRIGGER_TEXT,AAL_TEXT,PLCY_SD_END_NBR,SectionDetailEndorsementStartDate,SectionDetailEndorsementEndDate,
				Kalido_TransactionDateTime,TIV,TIV_EXCH_RT,OCC_LIMIT,OCC_EXCH_RT,AGG_LIAB_LIMIT,AGG_LIAB_EXCH_RT,AGG_SUBLIMIT_AMT,AGG_SUBLIMIT_EXCH_RT,ProductCode,LOBCode,INDUSTRY_CLASS,PUCCode,PLCY_SD_RSK_LOC_CD,
				PLCY_SD_AREA_2_CD,PLCY_SD_AREA_3_CD,SD_ORIG_CURR,source_key,'duplicate codes' AS error_description,GETDATE() AS insert_datetime 
				FROM AW_STG.kalido.att_plcy_sect_det WHERE source_key = @source_key AND be_cd IN (SELECT be_cd FROM #duplicate_codes)

				--step 4 Delete the duplicate rows in the staging tables
				EXEC (@delete_stmt) ;

		END

		/*------------policy level 4---------------*/
		IF (@policy_level = 4)
		BEGIN	
		
				--initialize & set variable values
				SET @staging_table = (CASE	WHEN @source_key IN (5,6,7) THEN 'dbo.stg_cbe_coverage_premium'
											WHEN @source_key IN (9,10)	THEN 'fgen.coverage'
											WHEN @source_key IN (11)	THEN 'websure.coverage' ELSE 'do nothing' END) 

				SET @delete_stmt = 'DELETE FROM EDW_Staging.' + @staging_table +  ' WHERE source_key = '+ CAST(@source_key AS VARCHAR(3)) + ' AND coveragecode IN (SELECT be_cd FROM #duplicate_codes)'
				SET @delete_stmt = CASE WHEN @staging_table = 'do nothing' THEN 'SELECT 1' ELSE @delete_stmt END 
				PRINT @delete_stmt

				--step 1 Clear previously alerted error rows for the source
				DELETE FROM EDW_Staging.error.coverage WHERE source_key = @source_key ;

				--step 2 Identify & list duplicate rows in Staging
				INSERT INTO #duplicate_codes (be_cd)		
				SELECT be_cd FROM AW_STG.kalido.att_cov WHERE source_key = @source_key GROUP BY be_cd HAVING COUNT(be_cd) > 1;

				--step 3 Load the duplicate rows in the error tables
				INSERT INTO edw_staging.error.coverage(
				policycode,sectioncode,sectiondetailcode,be_cd,cov_endrsmt_num,be_name,cov_type,cov_cat,cov_start_dt,cov_end_dt,kalido_transactiondatetime,cov_orig_curr,ded1_curr,
				ded2_curr,cov_prem,cov_prem_usd,cov_exch_rt,cov_limit_amt,cov_limit_usd,source_key,errordescription,insert_datetime)

				SELECT policycode,sectioncode,sectiondetailcode,be_cd,cov_endrsmt_num,be_name,cov_type,cov_cat,cov_start_dt,cov_end_dt,kalido_transactiondatetime,cov_orig_curr,ded1_curr,
				ded2_curr,cov_prem,cov_prem_usd,cov_exch_rt,cov_limit_amt,cov_limit_usd,source_key,'duplicate codes' AS error_description,GETDATE() AS insert_datetime FROM aw_stg.kalido.att_cov
				WHERE source_key = @source_key AND be_cd IN (SELECT be_cd FROM #duplicate_codes)

				--step 4 Delete the duplicate rows in the staging tables
				EXEC (@delete_stmt) ;

		END			
/*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

