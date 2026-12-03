
CREATE VIEW dbo.V_ALLOC_CEDED_INCURRED_LAYER1 as
SELECT reins_carrier, branch, treatyname, fintreaty, finproductgroup, accidentyear, poleffyear,
       sum(cast(ceded_paid_layer1 as money)) as ceded_paid_layer1, sum(cast(ceded_incurred_layer1 as money)) as ceded_incurred_layer1 from
   (SELECT case when a.carrier in ('DSI','AWAU','AWNAC') then a.carrier else 'DNA' end as reins_carrier,
           case when c.businessunitcode is null then 'FARMGTN' else c.businessunitcode end as Branch,
           a.treatyname, a.fintreaty, a.finproductgroup, a.accidentyear,
           YEAR(a.policy_effective_date) as poleffyear,
           CAST(a.itdpaiddarwincededlosslayer1 as money) + cast(a.itdpaiddarwincededalaelayer1 as money) as ceded_paid_layer1,
           CAST(a.itdincrddarwincededlosslayer1 as money)+ cast(a.itdincrddarwincededalaelayer1 as money)  as ceded_incurred_layer1
    from 
		IBNR.dbo.DW_REINS_CEDED_CLAIMS_SUMMARY a lEFT OUTER JOIN
		SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC b ON a.subid = b.subid LEFT OUTER JOIN 
		IBNR.dbo.AW_BRANCH c ON b.BRANCHDESC = c.BRANCHDESC 		
    where a.asofdate = (select max(z.asofdate) from IBNR.dbo.DW_REINS_CEDED_CLAIMS_SUMMARY z) 
) ty
GROUP BY reins_carrier, branch, treatyname, fintreaty, finproductgroup, accidentyear, poleffyear

