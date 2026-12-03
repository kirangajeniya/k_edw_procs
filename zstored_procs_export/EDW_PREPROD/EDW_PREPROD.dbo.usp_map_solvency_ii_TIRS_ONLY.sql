-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_map_solvency_ii_TIRS_ONLY


CREATE PROCEDURE dbo.usp_map_solvency_ii_TIRS_ONLY
AS 
/*****************************************************************************
  **   Name:		dbo.usp_map_solvency_ii_TIRS_ONLY
  **   Desc:		Post build fixes for TIRS data ONLY
  **   Tables:	Multiple
  **               
  **
  **    Date:		Author:             	Description:
  **    ----------    ------------            ----------------------------
  **    2021-06-10    Robert Mc Gonigle     Initial version, code removed from dbo.usp_map_solvency_ii and placed here.
  **    2023-12-15    Tom Pickrell          Update for Openbox EDW2
  **    2024-05-10    Ben Renshaw			Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name ) 
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1 ;
            SET @vn_error_state = 10 ;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE 
        BEGIN

            BEGIN TRY 

                --BEGIN TRANSACTION 

				DECLARE @vdt_partition_date DATETIME
				DECLARE @v_start_period VARCHAR(8)

				SELECT  @vdt_partition_date = current_partition_date
				FROM    EDW_PREPROD.dbo.partition_manager
				WHERE   table_name = 'ALL'

				set @v_start_period = convert(varchar(4),year(@vdt_partition_date)) + '/' + case when month(@vdt_partition_date) < 10 then '0' else '' end + convert(varchar(2),month(@vdt_partition_date))

				ALTER INDEX idx_rs_ri_acct_solii ON EDW_PREPROD.WHSUSR.RS_RI_ACCT REBUILD

				--Update lob_name for TIRS in RS_RI_ACCT
				
				UPDATE  rs
				SET     LOB_NAME = ISNULL(lc.LOB_NAME, 'Uncoded')
				FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
						LEFT OUTER JOIN ( SELECT    CONVERT(VARCHAR(20), byline_key) AS byline_key ,
													pr_cls_cd AS LOB_CD ,
													lc.desc_txt AS LOB_NAME
										  FROM      SRC_TIRS_DB.dbo.acct_byline ab
													LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lc ON lc.lob_cd = ab.pr_cls_cd
									   ) lc ON lc.byline_key = rs.BYLINE_KEY
				WHERE   CONTRACT_OID IN (
						SELECT  DISTINCT
								MAP_CONTRACT.BE_ID COLLATE database_default
						FROM    EDW_PREPROD.dbo.MAP_CONTRACT
						WHERE   PLCY_SRC = 'TIRS' )

				--Code solvency_II_regulatory_key in RS_RI_ACCT
				
				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
				SET     solvency_II_regulatory_key = solII.solvency_II_regulatory_key
				FROM	EDW_PREPROD.WHSUSR.RS_RI_ACCT riacct
					INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc on 
						riacct.CONTRACT_OID = mc.BE_ID and
						mc.END_DATE = (select MAX(x.END_DATE) from EDW_PREPROD.dbo.MAP_CONTRACT x where x.BE_ID = riacct.CONTRACT_OID) and
						mc.PLCY_SRC = 'OPENBOX'
					INNER JOIN EDW_PREPROD.cognos.att_cntrct_sec cs on mc.CNTRCT_SEC = cs.OLD_BE_ID and cs.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on 
						solII.source = mc.PLCY_SRC and
						isnull(solII.branch_name,'Uncoded') = isnull(mc.RPT_OFF_NAME,'Uncoded') and
						isnull(solII.product_group_name,'Uncoded') = isnull(mc.DIV_NAME,'Uncoded') and
						isnull(solII.product_department_name,'Uncoded') = isnull(mc.DEPT_NAME,'Uncoded') and
						isnull(solII.product_department_code,'Uncoded') = isnull(mc.DEPT_CD,'Uncoded') and
						isnull(solII.lob_name,'Uncoded') = isnull(mc.SUB_DEPT_NAME,'Uncoded') and
						isnull(solII.lob_code,'Uncoded') = isnull(mc.SUB_DEPT_CD,'Uncoded') and
						isnull(solII.prorata_or_xol,'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME,'Uncoded') and
						isnull(solII.treaty_or_fav,'Uncoded') = isnull(mc.TRTY_FAC_NAME,'Uncoded') and
						isnull(solII.property_or_casualty,'Uncoded') = isnull(case when mc.DIV_NAME like '%property%' then 'PROPERTY'
																			 when mc.DIV_NAME like '%marine%' then 'PROPERTY'
																			 else 'CASUALTY' END,'Uncoded') and
						solII.assumed_or_direct = 'assumed'
						AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')

				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
				SET     solvency_II_regulatory_key = solII.solvency_II_regulatory_key
				FROM	EDW_PREPROD.WHSUSR.RS_RI_ACCT riacct
					INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc on riacct.CONTRACT_OID = mc.BE_ID and mc.END_DATE = '12/31/9999' and	mc.PLCY_SRC = 'TIRS'
					INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs on mc.CNTRCT_SEC = cs.BE_ID and cs.END_DATE = '12/31/9999'
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds xlob on riacct.LOB_NAME = xlob.desc_txt collate database_default
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on xlob.annl_stmt_key = aslob.annl_stmt_key
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on 
						solII.source = mc.PLCY_SRC and
						isnull(solII.branch_name,'Uncoded') = isnull(mc.RPT_OFF_NAME,'Uncoded') and
						isnull(solII.product_group_name,'Uncoded') = isnull(mc.DIV_NAME,'Uncoded') and
						isnull(solII.product_department_name,'Uncoded') = isnull(mc.DEPT_NAME,'Uncoded') and
						isnull(solII.sub_product,'Uncoded') = isnull(mc.SUB_DEPT_NAME,'Uncoded') and
						isnull(solII.lob_name,'Uncoded') = isnull(riacct.LOB_NAME,'Uncoded') and
						isnull(solII.prorata_or_xol,'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME,'Uncoded') and
						isnull(solII.treaty_or_fav,'Uncoded') = isnull(mc.TRTY_FAC_NAME,'Uncoded') and
						isnull(solII.property_or_casualty,'Uncoded') = isnull(case when mc.DIV_NAME like '%property%' then 'PROPERTY'
																			 when mc.DIV_NAME like '%marine%' then 'PROPERTY'
																			 else 'CASUALTY' END,'Uncoded') and
						isnull(solII.transaction_ASLOB_code,'*') = isnull(aslob.annl_stmt_ln,'*') collate database_default and
						isnull(solII.is_lloyds,'Uncoded') = isnull(case when mc.RPT_OFF_NAME like '%lloyds%' then 'Lloyds' else 'Non-Lloyds' end,'Uncoded') and
						solII.assumed_or_direct = 'assumed'
						AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')

				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
				SET     solvency_II_regulatory_key = -9999
				where	solvency_II_regulatory_key is NULL
				 

				--Code solvency_II_regulatory_key in RS_RI_CLAIMS
				
				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
				SET     solvency_II_regulatory_key = solII.solvency_II_regulatory_key
				FROM	EDW_PREPROD.WHSUSR.RS_RI_CLAIMS riclaims
					INNER JOIN EDW_PREPROD.cognos.att_cntrct_sec cs on riclaims.CNTRCT_SEC_OID = cs.OLD_BE_ID and cs.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc on cs.OLD_BE_ID = mc.CNTRCT_SEC and mc.END_DATE = '12/31/9999' and mc.PLCY_SRC = 'OPENBOX'
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on 
						solII.source = mc.PLCY_SRC and
						isnull(solII.branch_name,'Uncoded') = isnull(mc.RPT_OFF_NAME,'Uncoded') and
						isnull(solII.product_group_name,'Uncoded') = isnull(mc.DIV_NAME,'Uncoded') and
						isnull(solII.product_department_name,'Uncoded') = isnull(mc.DEPT_NAME,'Uncoded') and
						isnull(solII.product_department_code,'Uncoded') = isnull(mc.DEPT_CD,'Uncoded') and
						isnull(solII.lob_name,'Uncoded') = isnull(mc.SUB_DEPT_NAME,'Uncoded') and
						isnull(solII.lob_code,'Uncoded') = isnull(mc.SUB_DEPT_CD,'Uncoded') and
						isnull(solII.prorata_or_xol,'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME,'Uncoded') and
						isnull(solII.treaty_or_fav,'Uncoded') = isnull(mc.TRTY_FAC_NAME,'Uncoded') and
						isnull(solII.property_or_casualty,'Uncoded') = isnull(case when mc.DIV_NAME like '%property%' then 'PROPERTY'
																			 when mc.DIV_NAME like '%marine%' then 'PROPERTY'
																			 else 'CASUALTY' END,'Uncoded') and
						solII.assumed_or_direct = 'assumed'
						AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')

				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
				SET     solvency_II_regulatory_key = solII.solvency_II_regulatory_key
				FROM	EDW_PREPROD.WHSUSR.RS_RI_CLAIMS riclaims
					INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM mtc on riclaims.CLM_TXN_OID = mtc.BE_ID and mtc.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs on riclaims.CNTRCT_SEC_OID = cs.BE_ID and cs.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc on cs.BE_ID = mc.CNTRCT_SEC and mc.END_DATE = '12/31/9999' and mc.PLCY_SRC = 'TIRS'
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds xlob on mtc.TIRS_LOB_NAME = xlob.desc_txt collate database_default
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on xlob.annl_stmt_key = aslob.annl_stmt_key
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on 
						solII.source = mc.PLCY_SRC and
						isnull(solII.branch_name,'Uncoded') = isnull(mc.RPT_OFF_NAME,'Uncoded') and
						isnull(solII.product_group_name,'Uncoded') = isnull(mc.DIV_NAME,'Uncoded') and
						isnull(solII.product_department_name,'Uncoded') = isnull(mc.DEPT_NAME,'Uncoded') and
						isnull(solII.sub_product,'Uncoded') = isnull(mc.SUB_DEPT_NAME,'Uncoded') and
						isnull(solII.lob_name,'Uncoded') = isnull(mtc.TIRS_LOB_NAME,'Uncoded') and
						isnull(solII.prorata_or_xol,'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME,'Uncoded') and
						isnull(solII.treaty_or_fav,'Uncoded') = isnull(mc.TRTY_FAC_NAME,'Uncoded') and
						isnull(solII.property_or_casualty,'Uncoded') = isnull(case when mc.DIV_NAME like '%property%' then 'PROPERTY'
																			 when mc.DIV_NAME like '%marine%' then 'PROPERTY'
																			 else 'CASUALTY' END,'Uncoded') and
						isnull(solII.transaction_ASLOB_code,'*') = isnull(aslob.annl_stmt_ln,'*') collate database_default and
						isnull(solII.is_lloyds,'Uncoded') = isnull(case when mc.RPT_OFF_NAME like '%lloyds%' then 'Lloyds' else 'Non-Lloyds' end,'Uncoded') and
						solII.assumed_or_direct = 'assumed'
						AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')

				UPDATE  EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
				SET     solvency_II_regulatory_key = -9999
				where	solvency_II_regulatory_key is NULL
				 

				--Code solvency_II_regulatory_key in rs_direct_claim

        /*Gather info for etl_controller*/
                        
                SET @vn_rows_processed = ROWCOUNT_BIG()
                SET @vn_last_processed_event_id = SCOPE_IDENTITY()
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id)
		                             
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     etl.dbo.DAY
                                               WHERE    today = 1
                                             )    

							/*Update etl_controller:*/
		           
                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @vn_max_event_id                                                                                     
		                                                                        
                --COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION ;
                    END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE() ;
                SET @vn_error_severity = ERROR_SEVERITY() ;
                SET @vn_error_state = ERROR_STATE() ;

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END

