CREATE VIEW rt.fac_layer_agg
            AS SELECT 
			layer_aggr_key ,
			section_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			ced_agg_amt ,
			ced_prod_amt ,
			lay_part1_agg_amt ,
			lay_part1_prod_amt ,
			lay_part2_agg_amt ,
			lay_part2_prod_amt ,
			lay_xs_agg_amt ,
			lay_xs_prod_amt ,
			trc_agg_amt ,
			trc_prod_amt ,
			delete_flg  FROM AW_SRC.tirs.fac_layer_agg

