#!/bin/env bash
curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs

curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs/bash
