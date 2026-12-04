KUBECONFIG=$(HOME)/.kube/dev
image=paskalmaksim/service-leader-election
tag:=$(shell git rev-parse --short HEAD)
platform=linux/amd64
extra_tags=

test:
	./scripts/validate-license.sh
	go fmt ./cmd/... ./pkg/...
	go vet ./cmd/... ./pkg/...
	go mod tidy
	go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest run -v

lint:
	ct lint --charts ./chart

build:
	go run github.com/goreleaser/goreleaser/v2@latest build --clean --snapshot --skip=validate
	mv dist/service-leader-election_linux_amd64_v1/service-leader-election ./service-leader-election-amd64
	mv dist/service-leader-election_linux_arm64_v8.0/service-leader-election ./service-leader-election-arm64
	docker buildx build --platform $(platform) --pull --push . -t $(image):$(tag) $(extra_tags)

run:
	go run -race ./cmd/main.go -kubeconfig=$(KUBECONFIG)

docker-publish:
	make build platform=linux/amd64,linux/arm64 extra_tags="-t $(image):latest"

deploy:
	kubectl -n service-leader-election scale deploy service-leader-election --replicas=0 || true
	helm upgrade service-leader-election ./chart \
	--install \
	--create-namespace \
	--namespace service-leader-election

restart:
	kubectl -n service-leader-election rollout restart deployment/service-leader-election

clean:
	kubectl delete ns service-leader-election