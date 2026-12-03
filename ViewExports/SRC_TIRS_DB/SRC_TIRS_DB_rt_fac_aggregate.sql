CREATE VIEW rt.fac_aggregate
            AS SELECT 
			aggr_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			excess_agg_amt ,
			excess_prod_amt ,
			part1_of_agg_amt ,
			part1_of_prod_amt ,
			part2_of_agg_amt ,
			part2_of_prod_amt ,
			xs_sir_agg_amt ,
			xs_sir_prod_amt ,
			xs_prim_agg_amt ,
			xs_prim_prod_amt ,
			policy_agg_amt ,
			policy_prod_amt ,
			xs_ded_agg_amt ,
			xs_ded_prod_amt ,
			xs_undln_agg_amt ,
			xs_undln_prod_amt  FROM AW_SRC.tirs.fac_aggregate

