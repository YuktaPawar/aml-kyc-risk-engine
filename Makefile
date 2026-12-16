.PHONY: install run test clean
install:
	pip install -r requirements.txt
run:
	PYTHONPATH=src python -m amlkyc.pipeline --customers 2000 --seed 42
test:
	PYTHONPATH=src pytest -q
clean:
	rm -f data/*.db powerbi/data_export/*.csv
