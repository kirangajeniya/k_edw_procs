-- Database: IPC
-- Schema: dbo
-- Procedure: populate_coverage_sp

CREATE PROCEDURE dbo.populate_coverage_sp
AS

/* 
    This procedure populates the Coverage table.  It gets its source information mostly from the ZUCEDF00
    table.  One thing to note about this procedure (and the design of the Coverage Info in general), is that 
    some fields will only be populated for a specific product type.

    This procedure also populates the Work_Coverage_Measures_and_Keys table, which will be used to
    populate the Underwriting_Fact table.

    This stored procedure assumes the population of the Coverage table is a complete refresh, and thus
    truncates the table before loading it.

    Tables Affected:
	-IPCre_Agency_Warehouse.dbo.Coverage (Truncate/Insert)
	-IPCre_Agency_Warehouse.dbo.Work_Coverage_Measures_and_Keys (Truncate/Insert)

    Stored Procedures Using this:
	-none

    Stored Procedures that are called from here:
	-convert_date_sp
	-lookup_code_sp

    Assumptions:
	-If any other products are offered, the design of the Coverage, as well as Underwriting_Fact needs
	 to be updated to reflect the new product fields (if there are any fields specific to the new product).  At 
	 the very least, this stored procedure will need to be updated to populate the existing fields according
	 to the new product type.
	-

    Outstanding Issues:
	-none

    Modifications:
	-991208: Changed Cursor build to pull current records from ZUCODF00 and endorsements from ZUCEDF00. This change is being applied due to 
		  inconsistencies found between the two files 'Current' records.
	 -JH010423 Updated field lengths on variables to prevent truncation
*/

DECLARE @covg_key 				int
DECLARE @original_currency 			char(3)
DECLARE @exchange_rate 			float
DECLARE @covg_start_date 			datetime
DECLARE @covg_end_date 			datetime
DECLARE @covg_endorsement_no 		char(3)
DECLARE @category_code 			char(3)
DECLARE @type_code 				char(4)
DECLARE @premium_limit 			char(10)
DECLARE @usage_desc 			char(20)
DECLARE @PL_CA_XL_flag 			char(3)
DECLARE @PL_major_limit 			char(10)
DECLARE @PL_no_of_lines 			int
DECLARE @PL_policy_duration 			int
DECLARE @PL_ppn_type_desc 			char(15)
DECLARE @PL_rating_basis_desc 		char(15)
DECLARE @PL_cession_pct 			float
DECLARE @PL_100_pct_EPI 			float
DECLARE @PL_min_retention_currency 		char(3)
DECLARE @PL_min_retention 			float
DECLARE @XL_co_reinsurance_pct 		float
DECLARE @XL_exposure_basis_desc 		char(20)
DECLARE @XL_LAE_terms_desc 		char(15)
DECLARE @XL_limit_basis_code 		char(3)
DECLARE @XL_limit_basis_desc 		char(15)
DECLARE @XL_major_covg 			char(15)
DECLARE @XL_ECO_pct 			float
DECLARE @XL_XPL_pct 			float
DECLARE @XL_rate_on_line 			float
DECLARE @XL_contract_limit 			float
DECLARE @LIMIT_contract_limit 		float
DECLARE @LIMIT_occurrence_limit 		float
DECLARE @XL_layer_attachment_currency 	char(3)
DECLARE @XL_layer_attachment 		float
DECLARE @XL_layer_limit_100_currency 	char(3)
DECLARE @XL_layer_limit 			float
DECLARE @XP_exposure_section_code 	char(3)
DECLARE @XP_exposure_section_desc 		char(20)
DECLARE @XP_no_of_reinstatements 		int
-- JH-20010423 - updated variable field lengths on truncated fields
--DECLARE @XP_profit_commission_flag 		char(3) 
DECLARE @XP_profit_commission_flag 		char(30) --  -JH010423
DECLARE @XP_major_covg 			char(15)
DECLARE @XP_subject_base 			float
DECLARE @XP_rein_at_pct 			float
DECLARE @XP_premium_rate 			float
DECLARE @XP_premium 			float
DECLARE @XP_developed_premium 		float
DECLARE @XP_minimum_premium 		float
DECLARE @LIMIT_base_liability_our_share 	float
DECLARE @LIMIT_original_liability_our_share 	float
DECLARE @PREM_base_premium_our_share 	float
DECLARE @PREM_original_premium_our_share 	float
DECLARE @covg_master_no 			char(6)
DECLARE @covg_master_seq 			char(3)
DECLARE @covg_section_seq 			char(3)
DECLARE @covg_section_dtl_seq 		char(3)
DECLARE @covg_seq 				char(3)
DECLARE @count_policy 			int


DECLARE @covg_start_date_input 		int
DECLARE @covg_end_date_input 		int
DECLARE @usage_code 			char(3)
DECLARE @product_type 			char(3)
DECLARE @XL_co_reinsurance_desc 		char(15)
DECLARE @CECV2F 				char(1)
DECLARE @CECVMJ 				char(1) 
DECLARE @CECVN1 				float
DECLARE @CECVN2 				float
DECLARE @RBBRDS 				char(30)
DECLARE @AVAVDS1 				char(30) 
DECLARE @AVAVDS2 				char(30)
DECLARE @AVAVDS3 				char(30)
DECLARE @CERTCD 				char(3)
DECLARE @CECVPR 				float
DECLARE @CED1OC 				char(3)
DECLARE @CEXSAM 				float
DECLARE @CED2OC 				char(3)
DECLARE @CERAAM 				float
DECLARE @CECVLA 				float
DECLARE @CECVA1 				float
DECLARE @CEPBAM 				float
DECLARE @CECVAP 				float

DECLARE @ded_group_seq 			char(3)
DECLARE @prev_covg_master_no 		char(6)
DECLARE @prev_covg_master_seq 		char(3)
DECLARE @prev_covg_section_seq 		char(3)
DECLARE @prev_covg_section_dtl_seq 		char(3)
DECLARE @prev_covg_seq 			char(3)
DECLARE @prev_covg_start_date_input 	int
DECLARE @prev_covg_end_date_input 		int
DECLARE @records_in 				int
DECLARE @internal_dups_flag 			char(10)
DECLARE @AC_Premium_flag 			char(3)

DECLARE @current_status 			char(15)
DECLARE @CECVMJ_desc 			char(20)

DECLARE @share_of_whole_pct 		float

/* Declare cursor to get all coverage information */
BEGIN

-- NC991209: Change to pull from both ZUCODF00 and ZUCEDF00
DECLARE covg_cur CURSOR
FOR
SELECT 	A.COOGCU, 		--original currency
	A.COEAEA, 		--exchange rate
	A.COCPST, 		--endorsement start date
	A.COCPED, 		--endorsement end date
	A.COEDNO, 		--endorsement no
	A.COCTCC, 		--category code
	A.COCTCO, 		--type code
	A.COCVUG, 		--usage code
	A.CORECD,		--product type
	A.COCV2F, 
	A.COCVMJ, 
	A.COCVN1, 
	A.COCVN2, 
	C.RBBRDS, 
	B.AVAVDS, 
	D.AVAVDS, 
	E.AVAVDS, 
	A.CORTCD, 
	A.COCVPR, 
	A.COD1OC, 
	A.COXSAM, 
	A.COD2OC, 
	A.CORAAM, 
	A.COCVLA, 
	A.COCVA1, 
	A.COPBAM, 
	A.COCVAP, 
	A.COMANU, 		--master no
	A.COMASE, 		--master seq
	A.CORKRS, 		--section seq
	A.COSDSQ, 		--section dtl seq
	A.COCVSQ,		--coverage seq
	A.CODGSQ		--deduction group seq
FROM 
	IPCre_Agency_Staging.dbo.ZUCODF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 B 
		ON (A.COCV1L=B.AVVLCD AND A.COCV1F=B.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRBDF00 C ON (A.CORTCD=C.RBRTCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 D ON (A.COCV2L=D.AVVLCD AND A.COCV2F=D.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E ON (A.COCV3L=E.AVVLCD AND A.COCV3F=E.AVAVCD)
UNION
SELECT A.CEOGCU, 		--original currency
	A.CEEAEA, 		--exchange rate
	A.CESTDT, 		--endorsement start date
	A.CEENDT, 		--endorsement end date
	A.CEEDNO, 		--endorsement no
	A.CECTCC, 		--category code
	A.CECTCO, 		--type code
	A.CECVUG, 		--usage code
	A.CERECD,		--product type
	A.CECV2F, 
	A.CECVMJ, 
	A.CECVN1, 
	A.CECVN2, 
	C.RBBRDS, 
	B.AVAVDS, 
	D.AVAVDS, 
	E.AVAVDS, 
	A.CERTCD, 
	A.CECVPR, 
	A.CED1OC, 
	A.CEXSAM, 
	A.CED2OC, 
	A.CERAAM, 
	A.CECVLA, 
	A.CECVA1, 
	A.CEPBAM, 
	A.CECVAP, 
	A.CEMANU, 		--master no
	A.CEMASE, 		--master seq
	A.CERKRS, 		--section seq
	A.CESDSQ, 		--section dtl seq
	A.CECVSQ,		--coverage seq
	A.CEDGSQ		--deduction group seq
FROM 
	IPCre_Agency_Staging.dbo.ZUCEDF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 B 
		ON (A.CECV1L=B.AVVLCD AND A.CECV1F=B.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRBDF00 C ON (A.CERTCD=C.RBRTCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 D ON (A.CECV2L=D.AVVLCD AND A.CECV2F=D.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E ON (A.CECV3L=E.AVVLCD AND A.CECV3F=E.AVAVCD)
WHERE	NOT EXISTS
		(SELECT 'x'
		 FROM ZUCODF00 X
		 WHERE X.COMANU = A.CEMANU
		     AND X.COMASE = A.CEMASE
		     AND X.CORKRS = A.CERKRS
		     AND X.COSDSQ = A.CESDSQ
		     AND X.COCVSQ = A.CECVSQ
		     AND X.COEDNO = A.CEEDNO)
ORDER BY A.COMANU, A.COMASE, A.CORKRS, A.COSDSQ, A.COCVSQ, A.COEDNO DESC

/* Comment out to pull from both ZUMADF00 and ZUMEDF00 --- NC991209
SELECT A.CEOGCU, 		--original currency
	A.CEEAEA, 		--exchange rate
	A.CESTDT, 		--endorsement start date
	A.CEENDT, 		--endorsement end date
	A.CEEDNO, 		--endorsement no
	A.CECTCC, 		--category code
	A.CECTCO, 		--type code
	A.CECVUG, 		--usage code
	A.CERECD,		--product type
	A.CECV2F, 
	A.CECVMJ, 
	A.CECVN1, 
	A.CECVN2, 
	C.RBBRDS, 
	B.AVAVDS, 
	D.AVAVDS, 
	E.AVAVDS, 
	A.CERTCD, 
	A.CECVPR, 
	A.CED1OC, 
	A.CEXSAM, 
	A.CED2OC, 
	A.CERAAM, 
	A.CECVLA, 
	A.CECVA1, 
	A.CEPBAM, 
	A.CECVAP, 
	A.CEMANU, 		--master no
	A.CEMASE, 		--master seq
	A.CERKRS, 		--section seq
	A.CESDSQ, 		--section dtl seq
	A.CECVSQ,		--coverage seq
	A.CEDGSQ		--deduction group seq
FROM 
	IPCre_Agency_Staging.dbo.ZUCEDF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 B 
		ON (A.CECV1L=B.AVVLCD AND A.CECV1F=B.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRBDF00 C ON (A.CERTCD=C.RBRTCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 D ON (A.CECV2L=D.AVVLCD AND A.CECV2F=D.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E ON (A.CECV3L=E.AVVLCD AND A.CECV3F=E.AVAVCD) 
ORDER BY A.CEMANU, A.CEMASE, A.CERKRS, A.CESDSQ, A.CECVSQ, A.CEEDNO DESC
*/

--truncate tables for complete refresh
truncate table IPCre_Agency_Warehouse.dbo.Coverage
truncate table IPCre_Agency_Warehouse.dbo.Work_Coverage_Measures_and_Keys


/* Insert Dummy record into covg table (covg_key = 0) */
SELECT @covg_key = 0
Insert into IPCre_Agency_Warehouse.dbo.Work_Coverage_Measures_and_Keys ([covg key]) values (@covg_key)
Insert into  IPCre_Agency_Warehouse.dbo.Coverage ([covg key], [covg effective date], [covg expiry date], [current flag], [internal dup flag]) 
								values (@covg_key, '01/01/2039', '01/01/2039',  'CURRENT', 'NODUPS')

/* Fetch thru cursor and insert into Coverages table */

OPEN covg_cur
FETCH NEXT FROM covg_cur
INTO	@original_currency,
	@exchange_rate ,
 	@covg_start_date_input ,
	@covg_end_date_input ,
	@covg_endorsement_no ,
	@category_code ,
	@type_code ,
	@usage_code ,
	@product_type ,
	@CECV2F, 
	@CECVMJ, 
	@CECVN1, 
	@CECVN2, 
	@RBBRDS, 
	@AVAVDS1, 
	@AVAVDS2, 
	@AVAVDS3, 
	@CERTCD, 
	@CECVPR, 
	@CED1OC, 
	@CEXSAM, 
	@CED2OC, 
	@CERAAM, 
	@CECVLA, 
	@CECVA1, 
	@CEPBAM, 
	@CECVAP, 
	@covg_master_no ,
	@covg_master_seq ,
 	@covg_section_seq ,
 	@covg_section_dtl_seq ,
 	@covg_seq ,
	@ded_group_seq

/* Initialize previous values */
SELECT @prev_covg_master_no = '0'
SELECT @prev_covg_master_seq =  '0'
SELECT @prev_covg_section_seq = '0'
SELECT @prev_covg_section_dtl_seq =  '0'
SELECT @prev_covg_seq =  '0'
SELECT @prev_covg_start_date_input = 0
SELECT @prev_covg_end_date_input = 0
SELECT @records_in =  0

/* Start While loop that will continue until cursor is completed */
while @@fetch_Status = 0
begin
	/*check to see if this record should be labeled current  (current records are determed by using the max endorsement number) */
	IF      (@prev_covg_master_no = @covg_master_no)
	AND (@prev_covg_master_seq = @covg_master_seq)
	AND (@prev_covg_section_seq = @covg_section_seq)
	AND (@prev_covg_section_dtl_seq = @covg_section_dtl_seq)
	AND (@prev_covg_seq = @covg_seq)
		BEGIN
			IF (@prev_covg_start_date_input = @covg_start_date_input)
			AND (@prev_covg_end_date_input = @covg_end_date_input)	
				BEGIN
					--if dates are idenical, this is a duplicate record, this record will be ignored when generating the fact table.
					SELECT @internal_dups_flag = 'DUPS'
				END
			ELSE
				BEGIN	
					SELECT @prev_covg_start_date_input = @covg_start_date_input
					SELECT @prev_covg_end_date_input = @covg_end_date_input
					SELECT @internal_dups_flag = 'NODUPS'
				END
			
			SELECT @current_status = 'NOT CURRENT'
			SELECT @count_policy = 0
		END
	ELSE
		BEGIN
			IF      (@prev_covg_master_no = @covg_master_no)
			AND (@prev_covg_master_seq = @covg_master_seq)
				BEGIN
					SELECT @count_policy = 0
				END
			ELSE
				BEGIN
					SELECT @count_policy = 1
				END

			SELECT @internal_dups_flag = 'NODUPS'
			SELECT @current_status = 'CURRENT'
			SELECT @prev_covg_master_no = @covg_master_no
			SELECT @prev_covg_master_seq = @covg_master_seq
			SELECT @prev_covg_section_seq = @covg_section_seq
			SELECT @prev_covg_section_dtl_seq = @covg_section_dtl_seq
			SELECT @prev_covg_seq = @covg_seq
			SELECT @prev_covg_start_date_input = @covg_start_date_input
			SELECT @prev_covg_end_date_input = @covg_end_date_input
		END


	/* transform date from integer to datetime */
	execute convert_date_sp @covg_start_date_input,  @covg_start_date output
	execute convert_date_sp @covg_end_date_input,  @covg_end_date output

	/* transform type code */
	IF @type_code = 'PREM'
		SELECT @premium_limit = 'Premium'

	IF @type_code = 'LIMI'
		SELECT @premium_limit = 'Limit'

	/* transform usage description */
	exec lookup_code_sp 'Coverage Usage', @usage_code, @usage_desc output

	/* transform @cecvmj */
	exec lookup_code_sp 'Major Coverage?', @CECVMJ, @CECVMJ_desc output

	/* PPN/Limit transformations */
	IF (@product_type = 'PPN') AND (@type_code = 'LIMI')
		BEGIN
			IF @CECV2F = 'N' 
				SELECT @PL_CA_XL_flag = 'NO'
			ELSE 
				SELECT @PL_CA_XL_flag = 'YES'

			SELECT @PL_no_of_lines = @CECVN1
			SELECT @PL_policy_duration = @CECVN2
			SELECT @PL_ppn_type_desc = @AVAVDS1
			SELECT @PL_rating_basis_desc = @RBBRDS
			SELECT @PL_cession_pct = @CECVPR
			SELECT @PL_100_pct_EPI = @CECVA1
			SELECT @PL_min_retention_currency = @CED1OC
			SELECT @PL_min_retention = @CEXSAM
		END
	ELSE
		BEGIN	
			SELECT @PL_CA_XL_flag = NULL
			SELECT @PL_no_of_lines = NULL
			SELECT @PL_policy_duration = NULL
			SELECT @PL_ppn_type_desc = NULL
			SELECT @PL_rating_basis_desc = NULL
			SELECT @PL_cession_pct = NULL
			SELECT @PL_100_pct_EPI = 0
			SELECT @PL_min_retention_currency = NULL
			SELECT @PL_min_retention = 0
		END

	/* XOL/Limit transformations */
	IF (@product_type = 'XOL') AND (@type_code = 'LIMI')
		BEGIN
			IF isnumeric(replace(@XL_co_reinsurance_desc, '%', ' ')) = 1
				BEGIN
					SELECT @XL_co_reinsurance_pct = replace(@XL_co_reinsurance_desc, '%', ' ')
				END
			ELSE
				BEGIN
					SELECT @XL_co_reinsurance_pct = 0
				END

			SELECT @XL_co_reinsurance_desc = @AVAVDS1
			SELECT @XL_exposure_basis_desc = @AVAVDS2
			SELECT @XL_LAE_terms_desc = @AVAVDS3
			SELECT @XL_limit_basis_code = @CERTCD
			SELECT @XL_limit_basis_desc = @RBBRDS
			SELECT @XL_ECO_pct = @CECVN1
			SELECT @XL_XPL_pct = @CECVN2
			SELECT @XL_rate_on_line = @CECVPR
			SELECT @XL_layer_attachment = @CERAAM
			SELECT @XL_layer_limit = @CEXSAM
		END
	ELSE
		BEGIN	
			SELECT @XL_co_reinsurance_pct = NULL
			SELECT @XL_exposure_basis_desc = NULL
			SELECT @XL_LAE_terms_desc = NULL
			SELECT @XL_limit_basis_code = NULL
			SELECT @XL_limit_basis_desc = NULL
			SELECT @XL_ECO_pct = NULL
			SELECT @XL_XPL_pct = NULL
			SELECT @XL_rate_on_line = NULL
			SELECT @XL_layer_attachment = 0
			SELECT @XL_layer_limit = 0
		END

	/* XOL/PREMIUM transformations */
	IF (@product_type = 'XOL') AND (@type_code = 'PREM')
		BEGIN
			SELECT @XP_exposure_section_code = @CERTCD
			SELECT @XP_exposure_section_desc = @RBBRDS
			SELECT @XP_no_of_reinstatements = @CECVN1
			SELECT @XP_profit_commission_flag = @AVAVDS2
			SELECT @XP_rein_at_pct = @CECVN2
			SELECT @XP_subject_base = @CEPBAM 
			SELECT @XP_premium_rate = @CECVPR
			SELECT @XP_premium = @CECVA1
			SELECT @XP_developed_premium = @CEXSAM
			SELECT @XP_minimum_premium = @CERAAM
		END
	ELSE
		BEGIN
			SELECT @XP_exposure_section_code = NULL
			SELECT @XP_exposure_section_desc = NULL
			SELECT @XP_no_of_reinstatements = NULL
			SELECT @XP_profit_commission_flag = NULL
			SELECT @XP_rein_at_pct = NULL
			SELECT @XP_subject_base = 0
			SELECT @XP_premium_rate = NULL
			SELECT @XP_premium = 0
			SELECT @XP_developed_premium = 0
			SELECT @XP_minimum_premium = 0
		END

	/* LIMIT ONLY transformations */
	IF (@type_code = 'LIMI') 
		BEGIN	
			SELECT @LIMIT_occurrence_limit = @CEPBAM
			SELECT @LIMIT_contract_limit = @CECVLA
		END
	ELSE
		BEGIN
			SELECT @LIMIT_occurrence_limit = 0
			SELECT @LIMIT_contract_limit = 0
		END	SELECT 	@covg_key = @covg_key + 1

	/* Insert Record into Coverage Table */
	INSERT INTO IPCre_Agency_Warehouse.dbo.Coverage
	VALUES (@covg_key ,				--covg key
		  @current_status ,			--current flag
		  @original_currency ,			--covg original currency
		  @exchange_rate ,			--covg exchange rate
		  @covg_start_date ,			--covg effective date
		  @covg_end_date ,			--covg expiry date
		  @covg_endorsement_no ,		--covg endorsement no
		  @premium_limit ,			--premium/limit
		  @CECVMJ_desc ,			--major limit
		  @PL_CA_XL_flag ,			--ca xl
		  @PL_no_of_lines ,			--lines
		  @PL_policy_duration ,			--policy duration
		  @PL_ppn_type_desc ,			--contract type
		  @PL_rating_basis_desc ,		--rating basis
		  @PL_cession_pct / 100 ,		--cession %
		  @XL_co_reinsurance_pct / 100 ,	--co-reinsurance
		  @XL_exposure_basis_desc ,		--exposure basis
		  @XL_LAE_terms_desc ,		--lae terms
		  @XL_limit_basis_desc ,			--limit basis desc
		  @XL_ECO_pct / 100,			--eco %
		  @XL_XPL_pct / 100,			--xpl %
		  @XP_exposure_section_desc ,		--exposure base
		  @XP_no_of_reinstatements ,		--no of reinstatements
		  @XP_profit_commission_flag ,		--profit commisssion
		  @XP_rein_at_pct / 100 ,		--rein @ %
		  @XP_premium_rate ,			--premium rate
		  @covg_master_no ,			--covg master no
		  @covg_master_seq ,			--covg master seq
		  @covg_section_seq ,			--covg section seq
		  @covg_section_dtl_seq ,		--covg sect dtl seq
		  @covg_seq ,				--covg seq
		  @ded_group_seq ,			--ded group seq
		  @internal_dups_flag )			--internal dup flag 

	/* Next, Insert Record into Work table that stores coverage measures along with coverage key 
	    This table will be used later on to generate the fact table */
	INSERT INTO IPCre_Agency_Warehouse.dbo.Work_Coverage_Measures_and_Keys
	VALUES (	@covg_key ,			--covg key
			@exchange_rate ,		--exchange rate
			@PL_100_pct_EPI ,		--orig cur 100% epi
			@PL_min_retention ,		--orig cur min retention
			@LIMIT_contract_limit ,		--orig cur contract limit
			@LIMIT_occurrence_limit ,	--orig cur occurrence limit
			@XL_layer_attachment , 	--orig cur layer attachment
			@XL_layer_limit ,		--orig cur layer limit
			@XP_subject_base ,		--orig cur subject base
			@XP_premium ,			--orig cur premium
			@XP_developed_premium ,	--orig cur developed prem
			@XP_minimum_premium ,	--orig cur minimum prem
			@count_policy )			--policy count

	/* Fetch Next record and continue */
	FETCH NEXT FROM covg_cur
	INTO	@original_currency,
		@exchange_rate ,
 		@covg_start_date_input ,
		@covg_end_date_input ,
		@covg_endorsement_no ,
		@category_code ,
		@type_code ,
		@usage_code ,
		@product_type ,
		@CECV2F, 
		@CECVMJ, 
		@CECVN1, 
		@CECVN2, 
		@RBBRDS, 
		@AVAVDS1, 
		@AVAVDS2, 
		@AVAVDS3, 
		@CERTCD, 
		@CECVPR, 
		@CED1OC, 
		@CEXSAM, 
		@CED2OC, 
		@CERAAM, 
		@CECVLA, 
		@CECVA1, 
		@CEPBAM, 
		@CECVAP, 
		@covg_master_no ,
		@covg_master_seq ,
 		@covg_section_seq ,
 		@covg_section_dtl_seq ,
 		@covg_seq ,
		@ded_group_seq


/* End While Loop */
end

--Update Statistics on Tablee
update statistics IPCre_Agency_Warehouse.dbo.Coverage
update statistics IPCre_Agency_Warehouse.dbo.Work_Coverage_Measures_and_Keys

CLOSE covg_cur
DEALLOCATE covg_cur


END





































