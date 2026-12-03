
CREATE VIEW dbo.V_EDW_PREM_ALLOC_LAST_MONTH
AS
    /**********************************************************************************
	**		Name:	dbo.V_EDW_PREM_ALLOC_LAST_MONTH
	**		Desc:	A view for allocated premium from Dragon to be sent to Procede 
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		10/29/2013		Tom Pickrell	initial view
	**		06/22/2015		Tom Pickrell	add treaty types 'PLQS2','First Nations Property'
	**		10/1/2015		Tom Pickrell	add treaty type 'Wood Frame'
	**		04/28/2016		Tom Pickrell	update view for IM 50 xs 100 treaty
	**		12/26/2016		Tom Pickrell	update view for First Nations Hab and Signature Golf
	**		12/26/2019		Tom Pickrell	update view for PL XOL treaty
	**		10/29/2020		Tom Pickrell	update view for C&S Environmental XOL treay
	**		
	**********************************************************************************/

SELECT v_darwin_trx.DARWIN_TRX_ID, v_darwin_trx.COVERAGE as COVERAGE_CODE, cast(alloctrx.reinsdata_id as nvarchar(11)) as REINSDATA_ID,
       alloctrx.LAYER_PREMIUM, cast(alloctrx.ACCOUNTING_PERIOD as datetime2) as ACCOUNTING_PERIOD, cast(alloctrx.CREATION_DATE as datetime2) as CREATION_DATE, 
       cast(DRI.TREATY_ID as nvarchar(4)) as TREATY_ID, DRI.TREATYNAME, DRI.LAYER_NUM as LAYER_NUMBER, DRI.TREATYLAYERDESC, v_darwin_trx.PRODUCTCODE, 
       v_darwin_trx.FINANCIAL_PRODUCT_GRP, v_darwin_trx.POLICY_TRX_EFF_DATE, v_darwin_trx.POLICY_EFF_DATE, v_darwin_trx.POLICY_EXP_DATE,
       v_darwin_trx.POLICY_EARNINGS_END_DATE, v_darwin_trx.POLICY_TRX_PROCESS_DATE, v_darwin_trx.POLICY_PRODUCT,
       case when v_darwin_trx.CARRIER_ABBREV = 'AWIC' then 'AWRE' else v_darwin_trx.CARRIER_ABBREV end as CARRIER_ABBREV,
       case when v_darwin_trx.POLICY_CARRIER = 'Allied World Insurance Company' then 'Allied World Reinsurance' else v_darwin_trx.POLICY_CARRIER end as POLICY_CARRIER,
       v_darwin_trx.BRANCHDESC, CAST(v_darwin_trx.TRXBRANCHBUCODE as nvarchar(15)) as TRXBRANCHBUCODE, 
       v_darwin_trx.POLICY_NUMBER, cast(cast(v_darwin_trx.POLICY_SUBID as int) as nvarchar(11)) as POLICY_SUBID, v_darwin_trx.POLICY_ACCOUNT_NUMBER,
       cast(case when v_darwin_trx.POLICY_ACCOUNT_STATE = 'XX' then 'MISC' else v_darwin_trx.POLICY_ACCOUNT_STATE end as nvarchar(100)) as POLICY_ACCOUNT_STATE,
       v_darwin_trx.POLICY_PRODUCER_NUMBER, v_darwin_trx.ASLOB, v_darwin_trx.AWLOBCODE, v_darwin_trx.EDWLOBCODE
from
    (SELECT treaty_id, 1 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer1_prm as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer1_prm <> 0 and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
     union all
     SELECT treaty_id, 2 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer2_prm as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer2_prm <> 0 and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
     union all
     SELECT treaty_id, 3 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer3_prm as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer3_prm <> 0 and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
     union all
     SELECT treaty_id, 4 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer4_prm as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer4_prm <> 0 and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
     union all
     SELECT treaty_id, 1 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer1_adj_prem as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer1_adj_prem <> 0 and layer1_adj_ratio is not null
     union all
     SELECT treaty_id, 2 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer2_adj_prem as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer2_adj_prem <> 0 and layer2_adj_ratio is not null
     union all
     SELECT treaty_id, 3 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer3_adj_prem as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer3_adj_prem <> 0 and layer3_adj_ratio is not null
     union all
     SELECT treaty_id, 4 as layer_number, reinsdata_id, darwin_trx_id, coverage_code, layer4_adj_prem as layer_premium, accounting_period, creation_date
       FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
      where layer4_adj_prem <> 0 and layer4_adj_ratio is not null) alloctrx INNER JOIN
        EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY DRI on alloctrx.TREATY_ID = DRI.TREATY_ID and alloctrx.layer_number = DRI.LAYER_NUM INNER JOIN
        SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC v_darwin_trx on
             alloctrx.darwin_trx_id = v_darwin_trx.darwin_trx_id and alloctrx.coverage_code = v_darwin_trx.COVERAGE
where (DRI.treaty_type in ('Medical Malpractice','Professional Lines','PL XOL','MCE&O Line Boost','iBind','General Casualty','Auto Carve Out','Inland Marine1','Primary Commercial Auto','General Casualty SW','PLQS2','First Nations Property','First Nations Habitational','Signature Golf','Wood Frame','C&S Primary Env') or
        (DRI.treaty_type = 'Inland Marine' and convert(int, DRI.treaty_id) >= 165))
and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,alloctrx.ACCOUNTING_PERIOD)+1,0)) = DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,(SELECT MAX(accounting_period_date) FROM AW_EDW.dbo.dragon_gross_earnings_detail))+1,0))

