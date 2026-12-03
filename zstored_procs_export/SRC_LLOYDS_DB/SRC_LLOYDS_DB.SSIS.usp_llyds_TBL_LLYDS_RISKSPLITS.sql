-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_TBL_LLYDS_RISKSPLITS


CREATE PROCEDURE SSIS.usp_llyds_TBL_LLYDS_RISKSPLITS
AS /*****************************************************************************
	**		Name:	SSIS.usp_llyds_TBL_LLYDS_RISKSPLITS
	**		Desc:	Lloyds Risk Splits
	**		Tables:  
					TBL_LLYDS_RISKSPLITS	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		02/20/2014	Tom Quinn		AWAL Logic
	**		23/08/2021	Colin Daley		SD-163153: changing is null replacement from NA to blank, as NA is a legitimate risk code
	**									Removing legacy TIRS data from delete and insert as this should never change. Adding flag to identify it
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
    SET @v_process_name = 'SSIS.usp_llyds_TBL_LLYDS_RISKSPLITS'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

        DELETE 
		FROM  edw_preprod.lloyds.TBL_LLYDS_RISKSPLITS 
		WHERE ISNULL(legacytirsflag,0) = 0; 
					
        WITH    riskcodes
                  AS ( SELECT   LTRIM(RTRIM(mst.MAPORF)) AS Policy_Reference ,
                                LTRIM(RTRIM(ext.MYCO01)) AS Risk_Code ,
                                ext.MYENU1 AS risk_code_split_pc
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                       WHERE    cov.COCTCO = 'LYRC'
                                AND cov.COSDSQ = '001'
                                AND --we select section 1 only as if they use the copy function in genius to create additional sections then multiple LYPM coverages are created however when the policy level attributes are changed only section 1 is updated 
                                mamabn IN ( 'SNGLYD', 'LLYSING' ,'LLYMIA','LLYBDA')
                     ),
                legacydetails
                  AS ( SELECT   LTRIM(RTRIM(mst.MAPORF)) AS Policy_Reference ,
                        LTRIM(RTRIM(ext.MYCO04))
                                   AS Risk_Code ,
                                100 AS risk_code_split_pc
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                       WHERE    ( mst.MACNCD IN ( 'AWLL', 'AWAL' ) )
                                AND ( ( mst.MAMAPC = 'CASP'
                                        AND cov.COCTCO = 'OCC'
                                      )
                                      OR ( mst.MAMAPC IN ( 'CASH', 'CASG' )
                                           AND cov.COCTCO = 'DATA'
                                         )
                                    )
                                AND cov.COSDSQ = '001'
                                AND mamabn IN ( 'SNGLYD', 'LLYSING' )
                                and LTRIM(RTRIM(ext.MYCO04))<>''
                     )
            INSERT  INTO edw_preprod.lloyds.TBL_LLYDS_RISKSPLITS
                    ( policynumber ,
                      riskcode ,
                      riskcodesplitpc,
					  legacytirsflag
                    )
                    SELECT  COALESCE(rc.policy_reference, ld.policy_reference) AS policynumber ,
                            COALESCE(rc.risk_code, ld.risk_code,'') AS risk_code ,
                            COALESCE(CASE WHEN rc.risk_code_split_pc = 0
                                          THEN 100
                                          ELSE rc.risk_code_split_pc
                                     END, ld.risk_code_split_pc,0) AS risk_code_split_pc,
							0 as legacytirsflag
                    FROM    riskcodes rc
                            FULL OUTER JOIN legacydetails ld ON ld.policy_reference = rc.policy_reference
                    UNION
                    SELECT  policynumber ,
                            riskcode ,
                            riskcodesplitpc,
							0 as legacytirsflag
                    FROM   
					(
						SELECT	P.sPolicyReference AS policynumber ,
								isnull(trc.sCode,'') AS riskcode ,
								isnull(rccsplit.dsplitpc,0) AS riskcodesplitpc,
								RANK() OVER (PARTITION BY p.lPolicyKey ORDER BY CASE WHEN p.lActivePolicyActivityKey = PS.lPolicyActivitykey THEN 1 ELSE 2 END, PS.lPolicyActivitykey DESC) [BestRiskCodeSplits]
						FROM    SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit rccsplit
						JOIN	SRC_LLOYDS_DB.dbo.TypeOfRiskCode trc ON rccsplit.lTypeOfRCCKey = trc.lTypeofRiskCodeKey
						JOIN	SRC_LLOYDS_DB.dbo.PolicySection ps ON rccsplit.lPolicySectionKey = ps.lPolicySectionKey
						JOIN	SRC_LLOYDS_DB.dbo.Policy P ON P.lPolicyKey = PS.lPolicyKey
															--AND p.lActivePolicyActivityKey = PS.lPolicyActivityKey Moved to ranking so that we can still get latest Risk Codes for cancelled policies
					) all_history WHERE [BestRiskCodeSplits] = 1
					UNION
                    SELECT  CONVERT(VARCHAR(10), tm.trty_no)
                            + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI AS ContractNumber ,
                            isnull(LTRIM(RTRIM(xx.risk_cd)),'') AS risk_code ,
                            isnull(tr.risk_pct,0) AS risk_code_split_pc,
							0 as legacytirsflag
                    FROM    SRC_TIRS_DB.dbo.trty_lloyds_risk tr
                            INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tr.trty_key
                            INNER JOIN SRC_TIRS_DB.dbo.xrf_lloyds_risk_cds xx ON xx.lloyds_risk_key = tr.lloyds_risk_key
                            INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
                    WHERE   ro.rpt_ofc_cd IN ( 10, 15, 16 ) -- Lloyds and Miami Lloyds Coverholder

					/* SD-163153 these are never deleted as static, commenting out insert
					--legacy tirs
					UNION
					SELECT 
					policynumber, 
					isnull(riskcode,''), 
					100 ,
					1 as legacytirsflag
					FROM edw_preprod.dbo.lookup_lloyds_openbox WHERE policynumber NOT IN
					(SELECT 
					CONVERT(VARCHAR(10), tm.trty_no) + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI AS contractnumber
					FROM    
					SRC_TIRS_DB.dbo.trty_lloyds_risk tr
					INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tr.trty_key
					INNER JOIN SRC_TIRS_DB.dbo.xrf_lloyds_risk_cds xx ON xx.lloyds_risk_key = tr.lloyds_risk_key
					INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd)
					AND policynumber NOT LIKE 'P%' 
					AND policynumber NOT LIKE '%/%'
					*/
					
						
			/* End of Logic */
			
						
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
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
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

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


