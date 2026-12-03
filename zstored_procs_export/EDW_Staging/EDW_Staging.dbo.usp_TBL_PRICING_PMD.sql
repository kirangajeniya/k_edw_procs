-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_TBL_PRICING_PMD


CREATE PROCEDURE dbo.usp_TBL_PRICING_PMD
AS 


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE 
		@v_process_name VARCHAR(100) ,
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
    SET @v_process_name = 'dbo.usp_TBL_PRICING_PMD'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */
			
			truncate table edw_staging.dbo.TBL_PRICING_PMD;

			
			
			   
        
			insert into edw_staging.dbo.TBL_PRICING_PMD 
			([policynumber] ,
	    [is_pmd_non_renewal] ,
	    [pmd_non_renewal_reason]  ,
	    [Expected_Loss_Ratio_Perc] ,
	    [Deductibles_Limits_Perc] ,
	    [Breadth_of_Cover_Perc] ,
	    [All_Other_Factors_Perc] ,
	    [Pure_Rate_Change_Perc],
      [Corp_Rate_Change_Perc],
      POLICY_SOURCE,
      POLICY_SECT_CD)
			
			SELECT	
ltrim(rtrim(mst.MAPORF)) as Policynumber,
case ltrim(rtrim(ext.MYC103)) when 'Y' then 'N' else 'Y' end as PMD_non_Renewal, --flip the flag to be consistent with OB
ltrim(rtrim(replace(ext.MYCO02,'',null))) as Non_Renewal_Reason,
isnull(ext.MYENU2,0) as Expected_Loss_Ratio_Perc,
isnull(ext.MYENU3,0) as Deductibles_Limits_Perc,
isnull(ext.MYENU4,0) as Breadth_of_Cover_Perc,
isnull(ext.MYENU5,0) as All_Other_Factors_Perc,
isnull(ext.MYENU6,0) as Pure_Rate_Change_Perc,
isnull(ext.MYENU8,0) as Corp_Rate_Change_Perc,
'GENIUS' AS POLICY_SOURCE,
NULL AS POLICY_SECT_CD
FROM	
SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
INNER JOIN	SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON 
  cov.COMANU = ced.M0MANU AND 
  cov.COMASE = ced.M0MASE AND 
  cov.CORKRS = ced.M0RKRS AND 
  cov.COSDSQ = ced.M0SDSQ AND 
  cov.COCVSQ = ced.M0CVSQ
INNER JOIN	SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON
  ced.M0EDSG = ext.MYEDSG
INNER JOIN	SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON
  cov.COMANU = mst.MAMANU AND 
  cov.COMASE = mst.MAMASE
WHERE	
  cov.COCTCO = 'LYPM' AND 
  cov.COSDSQ = '001'

union          
          
SELECT distinct
CONVERT(VARCHAR(10),tm.trty_no) + CONVERT(VARCHAR(10),tm.und_yr) AS ContractNumber
,case ltrim(rtrim(pmd_renewal)) when 'Y' then 'N' else 'Y' end as pmd_non_renewal_flag --flip the flag to be consistent with OB
,LTRIM(RTRIM(pmdr.pmd_non_renewal_desc)) pmd_non_renewal_desc
,isnull(pmd_lloyds_loss_ratio_pct,0) pmd_lloyds_loss_ratio_pct    
,ISNULL(pmd_deduct_limits_pct,0)    pmd_deduct_limits_pct
,ISNULL(pmd_cover_pct,0)      pmd_cover_pct
,ISNULL(pmd_other_factors_pct,0)    pmd_other_factors_pct
,ISNULL(pmd_adj_rate_chg_pct,0)     pmd_adj_rate_chg_pct
,0 as dummy_corp_rate_change
,'TIRS' AS POLICY_SOURCE,
NULL AS POLICY_SECT_CD

FROM 
SRC_TIRS_DB.dbo.trty_lloyds_pmd pmd
LEFT outer JOIN src_tirs_db.dbo.trty_master tm ON tm.trty_key = pmd.trty_key
LEFT outer JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_pmd_non_renewal_cds pmdr ON pmdr.[pmd_non_renewal_key] = pmd.[pmd_non_renewal_key]
where
ro.rpt_ofc_nm like '%Lloyds%'

union

SELECT   
P.sPolicyReference as policynumber,
case ps.bPMDNonRenewal when -1 then 'Y' else 'N' end as is_pmd_non_renewal,
null as non_renewal_description,
ISNULL(PS.dActualBenchmarkLossRatioPc,0) as loss_ratio,
ISNULL(ps.dDedExcessLimitPC,0) as deduction_excess_limit_percent,  
ISNULL(ps.dBreadthOfCoverPC,0) as breadth_of_cover_percent,
ISNULL(ps.dOtherFactorsPC,0) as other_factors_percent ,
ISNULL(ps.dPureRateChangePC, 0) as pure_rate_change_percent,
ISNULL(ps.dCorpRateChangePC, 0) as corp_rate_change_percent
,'OPENBOX' AS POLICY_SOURCE,
NULL AS POLICY_SECT_CD
FROM     
SRC_LLOYDS_DB.dbo.PolicySection PS 
inner JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA 
ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
inner JOIN SRC_LLOYDS_DB.dbo.Policy P 
ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySectionRARCStartPremium sp 
ON 	ps.lPolicySectionKey = sp.lPolicySectionKey 
left join SRC_LLOYDS_DB.dbo.Currency ccy
on sp.lCurrencyKey = ccy.LCURRENCYKEY
where P.sPolicyReference like 'P%'
			
  
 UNION
        SELECT --level1.RecordID,
         (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(pol.PolicyCode, '-9999') AS  VARCHAR(10)))))) AS PlcyNbr
        --, pol.PolicyStatus
        --, level1.TabName, level1.FormName
        , CASE level1.ExtraNumeric10
                  WHEN 1 THEN 'Y'
                  ELSE 'N'
                END AS is_pmd_non_renewal
        , NULL AS pmd_non_renewal_reason
        --, level1.ExtraInfo1 AS WebsureSectionCode -- these fields tell us what section detail or LOB to use.
        --, level1.ExtraInfo2
        , level1.ExtraNumeric1 AS Expected_Loss_Ratio_Perc
        , level1.ExtraNumeric2 AS Deductibles_Limits_Perc
        , level1.ExtraNumeric3 AS Breadth_of_Cover_Perc
        , level1.ExtraNumeric4 AS All_Other_Factors_Perc
        , level1.ExtraNumeric5 AS Pure_Rate_Change_Perc
        , level1.ExtraNumeric6 AS Corporate_Rate_Change_Perc
        ,'WEBSURE' AS POLICY_SOURCE,
        (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(pol.PolicyCode, '-9999') AS  VARCHAR(10)))))) + '_' + level1.ExtraInfo1 AS POLICY_SECT_CD
        FROM aw_stg.websure.qryEDW_Policy pol
        LEFT JOIN aw_stg.websure.tblExtraInfo level1
        ON pol.PolicyCode = level1.RecordID
        WHERE 1 = 1
        AND pol.SchemeCode IN (612, 672, 692)  -- 2024-02-01 Brent Dej  SD-270955  Include new Scheme 692 (GM Commericial UKC)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        --AND level1.RecordID = 399713
        --AND level1.RecordID = 378433
        AND level1.TabName = 'Rate Change'
        AND (NULLIF(level1.ExtraNumeric1, 0) IS NOT NULL
         OR NULLIF(level1.ExtraNumeric2, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric3, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric4, 0)IS NOT NULL
        OR NULLIF(level1.ExtraNumeric5, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric6, 0)  IS NOT NULL
        OR NULLIF(level1.ExtraNumeric10, 0)  IS NOT NULL
  )
			
			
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
                ROLLBACK TRANSACTION ;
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

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


