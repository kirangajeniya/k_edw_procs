

CREATE     VIEW [assumed].[DimContract]
AS
WITH TopsideL01 AS (
		SELECT x.CONTRACT_NBR
			,x.ReportingOfficeCode
			,x.ReportingOffice
			,x.L01
			,x.PLCY_SRC
			,x.CONTRACT_REFERENCE
		FROM (
			SELECT t.CONTRACT_NBR
				,t.ReportingOfficeCode
				,t.ReportingOffice
				,t.L01
				,t.PLCY_SRC
				,t.CONTRACT_REFERENCE
				,Instance = ROW_NUMBER() OVER (PARTITION BY t.CONTRACT_NBR ORDER BY t.ReportingOffice, t.L01, t.PLCY_SRC)
			FROM (
				SELECT CONTRACT_NBR = rtct.CONTRACT_NBR
					,ReportingOfficeCode = xro.rpt_ofc_cd COLLATE DATABASE_DEFAULT
					,ReportingOffice = rtct.RPT_OFC_NM
					,L01 = rtct.L01
					,PLCY_SRC = rtct.SOURCE
					,CONTRACT_REFERENCE = 'N/A'
				FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_TOPSIDE rtct
				LEFT JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc xro
					ON xro.rpt_ofc_nm = rtct.RPT_OFC_NM COLLATE DATABASE_DEFAULT
				UNION
				SELECT CONTRACT_NBR = rtut.CONTRACT_NBR
					,ReportingOfficeCode = xro.rpt_ofc_cd COLLATE DATABASE_DEFAULT
					,ReportingOffice = rtut.RPT_OFC_NM
					,L01 = rtut.L01
					,PLCY_SRC = rtut.SOURCE
					,CONTRACT_REFERENCE = 'N/A'
				FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_TOPSIDE rtut
				LEFT JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc xro
					ON xro.rpt_ofc_nm = rtut.RPT_OFC_NM COLLATE DATABASE_DEFAULT
				) t
			) x
		WHERE x.Instance = 1
	)
SELECT DimContractID = dc.DimContractID
	,StartDate = dc.StartDate
	,EndDate = dc.EndDate
	,BE_ID = dc.BE_ID
	,CONTRACT_NBR = dc.CONTRACT_NBR
	,PLCY_SRC = COALESCE(dc.PLCY_SRC, tl1.PLCY_SRC)
	,UNDERWRITING_YEAR = dc.UNDERWRITING_YEAR
	,ASSUMED_CEDED_FLG = dc.ASSUMED_CEDED_FLG
	,DataHash = dc.DataHash
	,inception_date = dc.inception_date
	,expiry_date = dc.expiry_date
	,new_renewal = dc.new_renewal
	,policy_coverage_type = dc.policy_coverage_type
	,underwriter_code = dc.underwriter_code
	,policy_source = dc.policy_source
	,source_key = dc.source_key
	,policy_status = dc.policy_status
	,cedant_code = dc.cedant_code
	,broker_code = dc.broker_code
	,broker_ref = dc.broker_ref
	,branch_code = dc.branch_code
	,sif_oif = dc.sif_oif
	,division_code = dc.division_code
	,department_code = dc.department_code
	,sub_department_code = dc.sub_department_code
	,division_name = dc.division_name
	,department_name = dc.department_name
	,sub_department_name = dc.sub_department_name
	,attachment_basis_name = dc.attachment_basis_name
	,pro_rata_xol_name = dc.pro_rata_xol_name
	,ceding_company_reference = dc.ceding_company_reference
	,group_name = dc.group_name
	,is_processed_by_claims_department = dc.is_processed_by_claims_department
	,billing_company_code = dc.billing_company_code
	,billing_company_reference = dc.billing_company_reference
	,policy_name = dc.policy_name
	,policy_type = dc.policy_type
	,effective_date = dc.effective_date
	,awac_lead = dc.awac_lead
	,UpdateDate = dc.UpdateDate
	,DataHashType1 = dc.DataHashType1
	,puk_code = dc.puk_code
	,puk_name = dc.puk_name
	,DimBillingID = dc.DimBillingID
	,DimAssuredID = dc.DimAssuredID
	,DimBrokerID = dc.DimBrokerID
	,DimMGAID = dc.DimMGAID
	,DimSchdlCompanyNameID = dc.DimSchdlCompanyNameID
	,DimTPAID = dc.DimTPAID
	,ReportingOfficeCode = COALESCE(dc.ReportingOfficeCode, tl1.ReportingOfficeCode)
	,ReportingOffice = COALESCE(dc.ReportingOffice, tl1.ReportingOffice)
	,L01 = COALESCE(dc.L01, tl1.L01)
	,AWAC_Estimated_Premium = dc.AWAC_Estimated_Premium
	,ROL = dc.ROL
	,Free = dc.Free
	,NumberAllowed = dc.NumberAllowed
	,ProRataAsToTime = dc.ProRataAsToTime
	,ProRataAsToAmt = dc.ProRataAsToAmt
	,ReinstatementBrokeragePct = dc.ReinstatementBrokeragePct
	,ReinstatementPremiumPct = dc.ReinstatementPremiumPct
	,management_base = dc.management_base
	,[Management_Expense_%] = dc.[Management_Expense_%]
	,First_adjustment_date = dc.First_adjustment_date
	,Last_adjustment_date = dc.Last_adjustment_date
	,Deficit_carry_forward = dc.Deficit_carry_forward
	,Profit_comission = dc.Profit_comission
	,Broker_Fee_Basis = dc.Broker_Fee_Basis
	,BrokerFee_Percentage = dc.BrokerFee_Percentage
	,cedng_comm_flat_pct = dc.cedng_comm_flat_pct
	,cedng_comm_ovrrd_orig_pls = dc.cedng_comm_ovrrd_orig_pls
	,block_basis_start = dc.block_basis_start
	,block_basis_end = dc.block_basis_end
	,expos_cd = dc.expos_cd
	,expos_name = dc.expos_name
	,premium_frequency_cd = dc.premium_frequency_cd
	,premium_frequency = dc.premium_frequency
	,Remittance_Days = dc.Remittance_Days
	,prem_tax_pct = dc.prem_tax_pct
	,Ultimate_Loss_Ratio = dc.Ultimate_Loss_Ratio
	,treaty_type = dc.treaty_type
	,treaty_accounting_mode = dc.treaty_accounting_mode
	,policy_coverage_type_cd = dc.policy_coverage_type_cd
	,original_underwriter_name = dc.original_underwriter_name
	,SourceCreatedDate = dc.SourceCreatedDate
	,AWAC_limit_USD = dc.AWAC_limit_USD
	,limit_attachment_USD = dc.limit_attachment_USD
	,pml_amount_USD = dc.pml_amount_USD
	,CONTRACT_REFERENCE = COALESCE(dc.CONTRACT_REFERENCE, tl1.CONTRACT_REFERENCE)
FROM EDW_PREPROD.assumed.DimContract dc
LEFT JOIN TopsideL01 tl1
	ON tl1.CONTRACT_NBR = dc.CONTRACT_NBR

